-- ======== 2.6.1-beta3: the recommended tooltip, and one press with a gamepad ========
-- Shweep on beta2: "use the recommended tooltip"; "this beta works in both keyboard/mouse and controller"; "but as for
-- controller.. are you sure there is no better way to do this, this kinda sucks tbh". Read in the game's own source
-- (Gethe/wow-ui-source, branch forever): the gamepad has no bags binding of its own (its bags are on the radial), so
-- beta2's second step was a trip through a menu, and its hint named the keyboard's B; OPENALLBAGS runs ToggleAllBags(),
-- which with the Controller UI on opens the game's one-bag window when none of its bags is shown; and the game's own
-- gamepad bindings are ordinary override bindings on UIParent, so a priority one of BagSmith's comes first.
-- So with a gamepad: while its choice rests on the Blizzard's Bags button, BagSmith stands ready (aside already, its own
-- bags still open) and A is the game's own bag command. One press, the player's own, runs the game's own opening.
--   1. Standing ready: the choice on the button, nothing of the game's run, A bound to the game's command.
--   2. A opens Blizzard's bags; BagSmith's close a frame later; closing them brings BagSmith back.
--   3. Letting go: the choice moves on, BagSmith's bags close, combat starts.
--   4. The other ways in while standing ready: the player's own bags button, a click with the mouse.
--   5. The words: the tooltip, and what a gamepad's player is told.
--   6. Without a gamepad nothing of this happens; and the build.

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	if o.layout then dofile("tests/layout.lua").install(M) end
	local pad = o.pad and dofile("tests/controller.lua")(M, { on = true }) or dofile("tests/controller.lua")(M, { uninstall = true })   -- (none left from an earlier boot)
	_G.ContainerFrameCombinedBags = CreateFrame("Frame", "ContainerFrameCombinedBags", ContainerFrameContainer)
	ContainerFrameCombinedBags:Hide()   -- the game's bags start closed
	M.screen = {}
	_G.UIErrorsFrame = { AddMessage = function(_, msg, r, g, b) M.screen[#M.screen + 1] = { msg, r, g, b } end }
	_G.GetBindingKey = o.keys   -- (nil: the game can't be asked, and Settings says B)
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local prof = { skin = o.skin or "modern", view = "icons", grp = "type" }
	for k, v in pairs(o.prof or {}) do prof[k] = v end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = prof }, whatsNewSeen = o.seen or "9.9.9", quickOffered = true }
	local n = M.loadAddon("BagSmith")
	n.version = "2.6.1-beta3"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	-- The game's own bags: its functions show and hide its one-bag window, and each call is counted, so a call BagSmith
	-- made would show. Under BagSmith's hidden frame the window is shown unseen, as in the game.
	M.game = { opened = 0, closed = 0, shows = 0, hides = 0, toggled = 0 }
	local open0, close0 = OpenAllBags, CloseAllBags
	-- (2.7.3-beta1) the game's ToggleBag, which its bag bar buttons call (tests/bagbar.lua): the backpack's shows or hides
	-- the one window. A mouse click on the Blizzard's Bags button is a secure button's now, pressing those buttons.
	local toggle0 = ToggleBag
	_G.ToggleBag = function(bag, ...)
		M.game.toggled = M.game.toggled + 1
		local r = toggle0(bag, ...)
		if bag == 0 then if ContainerFrameCombinedBags:IsShown() then ContainerFrameCombinedBags:Hide() else ContainerFrameCombinedBags:Show() end end
		return r
	end
	M.game.bar = dofile("tests/bagbar.lua")(M)
	_G.ContainerFrameSettingsManager = { IsUsingCombinedBags = function() return true end }   -- (this stand-in's game shows its bags as one window)
	_G.OpenAllBags = function(...) M.game.opened = M.game.opened + 1; local r = open0(...); ContainerFrameCombinedBags:Show(); return r end
	_G.CloseAllBags = function(...) M.game.closed = M.game.closed + 1; local r = close0(...); ContainerFrameCombinedBags:Hide(); return r end
	-- the game's own show and hide code for that window: it must only ever run from the game's own opening and closing
	ContainerFrameCombinedBags:SetScript("OnShow", function() M.game.shows = M.game.shows + 1 end)
	ContainerFrameCombinedBags:SetScript("OnHide", function() M.game.hides = M.game.hides + 1 end)
	M.faithfulVisibility = true
	UIParent:Show(); ContainerFrameContainer:Show()
	return n, M, n.Window.main, settle, pad
end
-- The player's bag key: the game toggles its bags by what it sees of its own window (shown or not), as the game does.
local function bagKey(M) M.blizOpen = ContainerFrameCombinedBags:IsShown(); ToggleAllBags() end
-- (2.7.3-beta1) a click of the mouse, as the game routes it (the secure button over the Blizzard's Bags button, where there is one)
local function click(b) require("mock").game.bar.mouseClick(b) end
local function said(M, from) local t = {}; for i = from, #M.log do t[#t + 1] = tostring(M.log[i]) end return table.concat(t, " // ") end
local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function counts(M) return ("%d/%d/%d/%d"):format(M.game.opened, M.game.closed, M.game.shows, M.game.hides) end


local function aKey(n) return n.Controller.KEY_SELECT end
-- A on the gamepad: the game runs what the key is bound to. BagSmith's binding while it stands ready is the game's own
-- bag command (the game's ToggleAllBags); with none, the game's own Select presses the chosen button.
local function pressA(n, M, pad)
	local b = pad.bindings[aKey(n)]
	if b and b.cmd == "OPENALLBAGS" then
		bagKey(M)
		-- the game hands its own bag window to the gamepad as it comes onto the screen: BagSmith's window loses it
		if ContainerFrameCombinedBags:IsVisible() then GamepadMode.FrameControlsManager:FrameShown(ContainerFrameCombinedBags) end
		return "command"
	end
	if pad.current and pad.current.GetScript and pad.current:GetScript("OnClick") then pad.current:GetScript("OnClick")(pad.current, "LeftButton"); return "click" end
	return "nothing"
end
local function blocked(pad, from) for i = from, #pad.calls do if tostring(pad.calls[i]):find("BLOCKED", 1, true) then return pad.calls[i] end end return nil end
-- BagSmith's bags opened as most players open them (the game's own bags button, so the game counts its own bags open,
-- unseen), with the gamepad on BagSmith's window (the stand-in gives a window the gamepad when it is shown to it)
local function openBags(n, M, settle)
	bagKey(M); settle()
	if not n.Window:IsShown() then bagKey(M); settle() end
	n.Window:Hide(); settle(); n.Window:Show(); settle()
end

------------------------------------------------------------------------
-- 1. Standing ready
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
	check(C.BAG_COMMAND == "OPENALLBAGS", "A's command is the game's own Open All Bags")
	local known = false
	for _, a in ipairs(n.KeyBinds.BAG_ACTIONS) do if a[1] == C.BAG_COMMAND then known = true end end
	check(known, "one of the game's bag commands BagSmith already reads keys for")
	openBags(n, M, settle)
	check(n.Window:IsShown() and C.boundView == V and CB:IsShown() and not CB:IsVisible(), "(control) BagSmith's bags open with the gamepad on them, the game's own counted open, unseen")
	check(H.armed == false and H.visiting == false and pad.bindings[aKey(n)] == nil, "(control) not standing ready; A is the game's own")
	local at, screen = #M.log + 1, #M.screen
	pad.select(V.frame, V.btnGlobal); settle()
	check(H.armed == false and pad.bindings[aKey(n)] == nil, "the choice on Global Inventory: nothing")
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == true and H.visiting == true, "the choice on Blizzard's Bags: BagSmith stands ready")
	check(n.Window:IsShown(), "its own bags still open")
	check(counts(M) == "1/0/0/0", "nothing of the game's called or run for it (" .. counts(M) .. ")")
	check(not CB:IsShown() and CB:GetParent() == ContainerFrameContainer and ContainerFrame3:GetParent() ~= H.parked, "the game's frames closed unseen and back in their own place")
	local b = pad.bindings[aKey(n)]
	check(b ~= nil and b.cmd == "OPENALLBAGS" and b.owner == C.bindOwner, "A is bound to the game's own bag command, on this window's keys")
	check(said(M, at) == "" and #M.screen == screen, "and nothing is said: nothing has been asked for yet")
	check(n.db.replaceBlizzardBags == true, "'Open with the Bag Keybind' as it was")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. A opens Blizzard's bags
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	local at, screen = #M.log + 1, #M.screen
	check(pressA(n, M, pad) == "command", "A runs the game's own command, not a press of BagSmith's button")
	check(CB:IsVisible() and counts(M) == "2/0/1/0", "one press: Blizzard's bags are open, by the game's own opening (" .. counts(M) .. ")")
	check(H.visiting == true, "a visit")
	check(n.Window:IsShown(), "BagSmith's own bags are still there in that press: they go a frame later, outside the game's opening")
	check(C.boundView ~= V and H.armed == false, "(the game's window has the gamepad now, and BagSmith's keys have let go)")
	settle()
	check(not n.Window:IsShown() and H.armed == false and H.visiting == true, "a frame later BagSmith's own bags are closed")
	check(pad.bindings[aKey(n)] == nil, "and A is the game's own again")
	check(said(M, at) == "" and #M.screen == screen, "nothing needed saying")
	check(counts(M) == "2/0/1/0", "BagSmith ran nothing of the game's on the way (" .. counts(M) .. ")")
	-- closed by the player (B: the game hides its own window), and BagSmith is back
	CB:Hide(); settle()
	check(H.visiting == false and CB:GetParent() == H.parked and not n.Window:IsShown(), "closed with B: the visit over, the frames parked")
	bagKey(M); settle()
	check(n.Window:IsShown() and not CB:IsVisible(), "the bags button opens BagSmith's bags again")
	-- and once more, from the start
	n.Window:Hide(); settle(); n.Window:Show(); settle()
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed and pad.bindings[aKey(n)] and pad.bindings[aKey(n)].cmd == "OPENALLBAGS", "(standing ready again)")
	pressA(n, M, pad); settle()
	check(CB:IsVisible() and not n.Window:IsShown() and H.visiting, "a second time: the same")
	CB:Hide(); settle()
	check(H.visiting == false, "(over)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- opened and closed again before BagSmith's bags had gone: back to standing ready, the choice still on the button
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	pressA(n, M, pad)
	CB:Hide(); GamepadMode.FrameControlsManager:FrameHidden(CB)   -- (the game closes its window and gives the gamepad back to the one left)
	settle()
	-- (By design since 2.7.0-beta1: 2.6.1's card, which opened by itself over the bags in this set and took the gamepad
	-- when the game gave it back, is gone; 2.7's is seen already here. So the gamepad comes back to the bags, its choice
	-- still on the button, and BagSmith stands ready again, as this case's first line says.)
	check(n.Window:IsShown() and H.armed == true and H.visiting == true and pad.bindings[aKey(n)] ~= nil and pad.bindings[aKey(n)].cmd == "OPENALLBAGS",
		"opened and shut within the frame: BagSmith's bags never left, and it stands ready again, the choice still on the button")
	n.Window:Hide(); settle(); n.Window:Show(); settle()
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == true and pad.bindings[aKey(n)] ~= nil and pad.bindings[aKey(n)].cmd == "OPENALLBAGS", "and with the gamepad back on the button it stands ready as before")
	pad.select(V.frame, V.btnGlobal); settle()
	check(H.armed == false and H.visiting == false and CB:GetParent() == H.parked, "(and lets go when the choice moves on)")
	check((n.errors or 0) == 0, "no errors")
end

do
	-- opened and shut again by the player's own bags button, the gamepad never leaving BagSmith's window: the visit is
	-- over, and with the choice still on the button BagSmith stands ready afresh (aside again, not half way)
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	bagKey(M); CB:Hide()
	settle()
	check(n.Window:IsShown() and H.armed == true and H.visiting == true, "opened and shut at once, the choice still on the button: ready again, and aside again with it")
	check(CB:GetParent() == ContainerFrameContainer and pad.bindings[aKey(n)] ~= nil and pad.bindings[aKey(n)].cmd == "OPENALLBAGS", "the game's frames in their own place, A the game's command")
	pad.select(V.frame, V.btnGlobal); settle()
	check(H.armed == false and H.visiting == false and CB:GetParent() == H.parked, "(and lets go when the choice moves on)")
	-- an item in hand: A stays the game's own (X puts the item down; nothing is opened under a held item)
	M.cursorItem = 2589; M.fire("CURSOR_CHANGED"); settle()
	check(C:Holding(V) == true, "(control) an item in hand that this window could take")
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == false and pad.bindings[aKey(n)] == nil, "with an item in hand BagSmith doesn't stand ready")
	M.cursorItem = nil; M.fire("CURSOR_CHANGED"); settle()
	pad.select(V.frame, V.btnGlobal); pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == true, "hand empty again: ready")
	pad.select(V.frame, V.btnGlobal); settle()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Letting go
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
	openBags(n, M, settle)
	-- the choice moves on
	pad.select(V.frame, V.btnBlizzard); settle()
	pad.select(V.frame, V.btnGlobal); settle()
	check(H.armed == false and H.visiting == false, "the choice moves on: BagSmith stands in again")
	check(CB:GetParent() == H.parked and ContainerFrame3:GetParent() == H.parked, "the game's frames wait under its hidden frame again")
	check(pad.bindings[aKey(n)] == nil, "A is the game's own Select again")
	check(counts(M) == "1/0/0/0", "nothing of the game's run either way (" .. counts(M) .. ")")
	bagKey(M); settle()
	check(not n.Window:IsShown(), "and the bags button closes BagSmith's bags, as ever")
	-- BagSmith's bags closed while it stood ready
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed, "(standing ready)")
	n.Window:Hide(); settle()
	check(H.armed == false and H.visiting == false and CB:GetParent() == H.parked and pad.bindings[aKey(n)] == nil, "BagSmith's bags closed: no more, and no visit left behind")
	check(V.btnBlizzard:IsShown() and C:OnBlizzardButton(V, V.btnBlizzard) == false, "a choice left on the button of a closed window is no choice")
	openBags(n, M, settle)
	check(n.Window:IsShown() and not CB:IsVisible(), "the bags button opens BagSmith's bags")
	-- combat starts: let go before the game locks its frames and keys
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed, "(standing ready)")
	local from = #pad.calls + 1
	pad.fight(true); settle()
	check(H.armed == false and H.visiting == false and CB:GetParent() == H.parked, "combat starts: let go at once, the frames parked while they still can be")
	check(pad.bindings[aKey(n)] == nil and blocked(pad, from) == nil, "A given back before the game locks its keys (" .. tostring(blocked(pad, from)) .. ")")
	pad.select(V.frame, V.btnGlobal); pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == false and pad.bindings[aKey(n)] == nil, "in combat: never standing ready")
	pad.fight(false); settle()
	check(H.armed == false and H.visiting == false and CB:GetParent() == H.parked, "combat over: nothing was left waiting (with a gamepad BagSmith's bags close when combat starts)")
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == true and pad.bindings[aKey(n)] ~= nil and pad.bindings[aKey(n)].cmd == "OPENALLBAGS", "and with the bags open again, the choice on the button stands ready as before")
	pad.select(V.frame, V.btnGlobal); settle()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. The other ways in while standing ready
------------------------------------------------------------------------
do
	-- the player's own bags button (the radial's): the same as A
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed, "(standing ready)")
	bagKey(M); settle()
	check(CB:IsVisible() and not n.Window:IsShown() and H.visiting and not H.armed, "the player's own bags button while standing ready: Blizzard's bags, BagSmith's closed")
	CB:Hide(); settle()
	check(H.visiting == false, "(over)")
	-- a click with the mouse on the button: BagSmith's bags close and it says what opens Blizzard's (beta2's way)
	openBags(n, M, settle)
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed, "(standing ready)")
	local at = #M.log + 1
	click(V.btnBlizzard); settle()
	check(not n.Window:IsShown() and H.visiting == true and H.armed == false and not CB:IsShown(), "a click while standing ready: BagSmith's bags close, the visit waits for the player's press")
	check(said(M, at):find(H.VISIT_BEGUN_PAD, 1, true) ~= nil and M.screen[#M.screen][1] == H.VISIT_HINT_PAD, "and it says so, in a gamepad's words")
	bagKey(M); settle()
	check(CB:IsVisible() and H.visiting, "the player's bags button then opens Blizzard's")
	CB:Hide(); settle()
	-- during a visit BagSmith never stands ready a second time
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle(); bagKey(M); settle()
	n.Window:Show(); settle()
	check(H.visiting and CB:IsVisible() and n.Window:IsShown(), "(a visit, BagSmith's bags opened beside Blizzard's)")
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == false and pad.bindings[aKey(n)] == nil, "the choice on the button during a visit: A stays the game's own")
	CB:Hide(); settle()
	check(H.armed == true and n.Window:IsShown() and pad.bindings[aKey(n)] ~= nil, "that visit over, the choice still on the button, BagSmith's bags open: standing ready, as it would be from the start")
	pad.select(V.frame, V.btnGlobal); settle()
	check(H.armed == false and H.visiting == false and CB:GetParent() == H.parked, "(and lets go when the choice moves on)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The words
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot({ pad = true, layout = true })
	local View, H = n.View, n.Hooks
	check(View.BLIZZARD_BAGS_SUB == "Click, then press your bag key to open Blizzard's bags. BagSmith is back when you close them.", "the tooltip Shweep picked")
	-- (by design since 2.7.0-beta1) with the Controller UI on: the gamepad's choice on the button, it opens them in the one
	-- press; the mouse on it while the choice is elsewhere is the one case still two steps, and says so
	check(View.BLIZZARD_BAGS_SUB_PAD == "Opens Blizzard's bags. BagSmith is back when you close them." and V.btnBlizzard.tipSub() == View.BLIZZARD_BAGS_SUB,
		"with the Controller UI on and the gamepad's choice elsewhere, the mouse's tip is the two steps")
	n.Window:Show(); settle()
	pad.select(V.frame, V.btnBlizzard); settle()
	check(H.armed == true and V.btnBlizzard.tipSub() == View.BLIZZARD_BAGS_SUB_PAD, "with the gamepad's choice on it, it says only that it opens them: A does, in the one press")
	n.Window:Hide(); settle()
	check(H.VISIT_BEGUN_PAD == "BagSmith is standing aside. Open your bags again and Blizzard's bags will open. BagSmith is back when you close them."
		and H.VISIT_HINT_PAD == "Open your bags again for Blizzard's bags", "a gamepad's words when the press is still the player's to make")
	local chat, hint = H:VisitWords()
	check(H:BagKeyWords() == nil and chat == H.VISIT_BEGUN_PAD and hint == H.VISIT_HINT_PAD, "with the Controller UI on, the keyboard's B is never named")
	-- a pad button the player put on the bags is named
	local n2, M2, V2, settle2 = boot({ pad = true, layout = true, keys = function(action) if action == "TOGGLEBACKPACK" then return "B", "PADBACK" end end })
	local chat2, hint2 = n2.Hooks:VisitWords()
	check(n2.KeyBinds:BagPadKey() == "PADBACK" and n2.Hooks:BagKeyWords() == "your bags button (PADBACK)" and hint2 == "Press your bags button (PADBACK) for Blizzard's bags"
		and chat2:find("Press your bags button (PADBACK) and Blizzard's bags will open.", 1, true) ~= nil, "a pad button on the bags is named (" .. tostring(hint2) .. ")")
	-- without the Controller UI: the keyboard's words, as beta2 had them
	local n3, M3, V3, settle3 = boot({})
	local chat3, hint3 = n3.Hooks:VisitWords()
	check(V3.btnBlizzard.tipSub() == n3.View.BLIZZARD_BAGS_SUB_PAD and hint3 == "Press your bag key (B) for Blizzard's bags" and chat3 == n3.Hooks.VISIT_BEGUN:format("your bag key (B)"),
		"without it: the one-press tip (by design since 2.7.0-beta1), and the keyboard's words for when the press is still the player's")
	-- the card and the changelog say the gamepad's one press
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.0" then return x end end return { items = {} } end)(n.WhatsNew)   -- (by design since 2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch": 2.7.2's card is the first entry now, an update under 2.7's tab; 2.7's own is found by its version)
	-- (by design since 2.7.0-beta1: no 2.6.1; 2.7's card and changelog say one press for everyone, Shweep's words)
	check(e.v == "2.7.0" and e.items[3]:find("click the new button at the top right of your bags and Blizzard's own bags open this once.", 1, true) ~= nil,
		"the card's item for the button: one press")
	local log = readAll("BagSmith/CHANGELOG.md")
	local sec = log:sub((log:sub(1, 9) == "## 2.7.0\n" and 1) or ((log:find("\n## 2.7.0\n", 1, true) or 0) + 1), (log:find("\n## 2.6.0\n", 1, true)))   -- (by design since 2.7.1-beta2: 2.7.0's own section, from its heading; a patch's section now sits above it with headings and words of its own)
	local flat = sec:gsub("\n  ", " ")
	check(flat:find("Click it and Blizzard's own bags open this once, for the few things only they can do.", 1, true) ~= nil, "the changelog too")
	for line in sec:gmatch("[^\n]+") do if #line > 116 then check(false, "a changelog line too long: " .. line) end end
	local all = table.concat(e.items, " ") .. " " .. e.note .. " " .. sec .. View.BLIZZARD_BAGS_SUB .. View.BLIZZARD_BAGS_SUB_PAD .. H.VISIT_BEGUN_PAD .. H.VISIT_HINT_PAD
	check(not all:find("\226\128\148", 1, true) and not all:find("add%-on") and not all:find("in a fight", 1, true) and not all:find("Gamepad", 1, true) and not all:find("controller", 1, true),
		"in the words players know: gamepad, addon, in combat")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0 and (n3.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. Without a gamepad; and the build
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({})
	local C, H = n.Controller, n.Hooks
	n.Window:Show(); settle()
	check(C:OnBlizzardButton(V, V.btnBlizzard) == false and H.armed == false, "without the Controller UI BagSmith never stands ready")
	check(H:Arm() == true and H.armed, "(Arm itself would)")
	H:Disarm()
	check(H.armed == false and H.visiting == false, "(and Disarm lets go)")
	-- Arm's own refusals, whatever the gamepad's code asks: in combat, and with BagSmith's bags shut
	M.combat = true
	check(H:Arm() == false and H.armed == false and H.visiting == false, "never ready in combat")
	M.combat = false
	n.Window:Hide(); settle()
	check(H:Arm() == false and H.armed == false, "never ready with BagSmith's bags shut")
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle()
	-- (by design since 2.7.0-beta1: with the Controller UI off the click opens them itself, by the game's OpenAllBags)
	-- (by design since 2.7.3-beta1: one press still, by the game's own bag bar buttons; BagSmith calls no OpenAllBags)
	check(H.visiting and not n.Window:IsShown() and ContainerFrameCombinedBags:IsVisible() and counts(M) == "0/0/1/0" and M.game.toggled == 2, "the click opens Blizzard's bags in one press, the game's own buttons pressed for it (" .. counts(M) .. ", " .. M.game.toggled .. ")")
	bagKey(M); settle()
	check(H.visiting == false, "(over)")
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.1%-beta[3-9]") or toc:find("\n## Version: 2%.6%.1%-beta%d%d") or toc:find("\n## Version: 2%.6%.[1-9]%d*\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.1-beta3 or later")
	-- still nothing of the game's called: the hooks file and the gamepad's
	for _, file in ipairs({ "BagSmith/Core/Hooks.lua", "BagSmith/Core/Controller.lua" }) do
		local code = readAll(file):gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
		local called = {}
		for _, fn in ipairs({ "OpenAllBags", "CloseAllBags", "ToggleAllBags", "OpenBackpack", "CloseBackpack", "ToggleBackpack", "OpenBag", "CloseBag", "ToggleBag" }) do
			for _ in code:gmatch("[^%w_\"]" .. fn .. "%s*%(") do called[#called + 1] = fn end
			if code:find("pcall%(%s*" .. fn .. "[%s,%)]") then called[#called + 1] = "pcall " .. fn end
		end
		-- (by design since 2.7.0-beta1: the hooks file calls one, once, in the button's click with the Controller UI off)
		-- (by design since 2.7.3-beta1: none again, in either file; the one press is a secure button's)
		check(table.concat(called, ", ") == "", file .. " calls none of the game's bag functions (" .. table.concat(called, ", ") .. ")")
	end
	check((n.errors or 0) == 0, "no errors")
end
