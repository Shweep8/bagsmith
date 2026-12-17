-- ======== 2.6.1-beta2: the Blizzard's Bags button, the other way ========
-- beta1's button opened Blizzard's bags itself, in the same press (BagSmith calling OpenAllBags), as Shweep asked: "I
-- want you to build it the way I asked, and then if it doesn't work, then we can always revert the other way". His
-- report from the game: ADDON_ACTION_FORBIDDEN, BagSmith, SetPreferredGamepadInteractTarget, from the game's own
-- closing (Menu > FrameControlsManager > SmartNavigation > the gamepad action bars' UpdateInteractIcons): "this was
-- after swapping to Blizz bags using gamepad and then closing them w/ B". Opened from BagSmith's code, what Blizzard's
-- bags then do runs under BagSmith's mark, and the game refuses its protected calls there.
-- So the other way: the button only makes BagSmith step aside, and the press that opens Blizzard's bags is the
-- player's own bag key. BagSmith calls none of the game's bag functions, and neither shows nor hides one of the game's
-- bag frames while it can be seen, so none of the game's own code runs from BagSmith's press.
--   1. The press: BagSmith steps aside and runs nothing of the game's.
--   2. The player's bag key opens Blizzard's bags; closing them brings BagSmith back.
--   3. What the press says, with the bag key's name; and in combat.
--   4. BagSmith's bags opened during a visit.
--   5. Combat during a visit.
--   6. With a gamepad.
--   7. The words and the build.

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
-- (By design since 2.7.0-beta1: Shweep, "yes bring back one press for mouse and keyboard".) With the Controller UI off a
-- click now opens Blizzard's bags itself, so the two steps this set is about are what a mouse click does with the
-- Controller UI ON, where BagSmith still opens nothing itself: the set boots with it on. Where a check needs it off
-- (the keyboard's words, BagSmith's bags opened in combat), it boots with pad = false and M.game.stuck, the game's
-- OpenAllBags bringing nothing onto the screen (it does nothing while it counts a bag open), which is when the click
-- falls back to the two steps and says them. The one press itself: tests/releases/2.7/core_2_7_0_beta1_tests.lua.
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	if o.layout then dofile("tests/layout.lua").install(M) end
	local pad = (o.pad ~= false) and dofile("tests/controller.lua")(M, { on = true }) or dofile("tests/controller.lua")(M, { uninstall = true })   -- (none left from an earlier boot)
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
	n.version = "2.6.1-beta2"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local settle = function() for _ = 1, 8 do M.runTimers() end end
	-- The game's own bags: its functions show and hide its one-bag window, and each call is counted, so a call BagSmith
	-- made would show. Under BagSmith's hidden frame the window is shown unseen, as in the game.
	M.game = { opened = 0, closed = 0, shows = 0, hides = 0 }
	local open0, close0 = OpenAllBags, CloseAllBags
	_G.OpenAllBags = function(...) M.game.opened = M.game.opened + 1; local r = open0(...); if not M.game.stuck then ContainerFrameCombinedBags:Show() end; return r end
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
local function click(b) b:GetScript("OnClick")(b, "LeftButton") end
local function said(M, from) local t = {}; for i = from, #M.log do t[#t + 1] = tostring(M.log[i]) end return table.concat(t, " // ") end
local function readAll(path) local f = assert(io.open(path, "rb")); local s = f:read("*a"); f:close(); return s end
local function counts(M) return ("%d/%d/%d/%d"):format(M.game.opened, M.game.closed, M.game.shows, M.game.hides) end

------------------------------------------------------------------------
-- 1. The press: BagSmith steps aside and runs nothing of the game's
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({})
	local H, b, CB = n.Hooks, n.Window.main.btnBlizzard, ContainerFrameCombinedBags
	-- the bags as most players have them when they reach for the button: opened with the bag key, so the game counts
	-- its own bags open too, unseen under BagSmith's hidden frame
	bagKey(M); settle()
	check(n.Window:IsShown() and CB:IsShown() and not CB:IsVisible() and CB:GetParent() == H.parked, "(control) the bag key: BagSmith's bags open, the game's own counted open, unseen")
	check(not H:BlizzardBagsShown(), "(control) which is not one of Blizzard's bags on the screen")
	check(counts(M) == "1/0/0/0", "(control) the game opened its bags once, and none of its window's show or hide code ran (" .. counts(M) .. ")")
	local saved = n.db.replaceBlizzardBags
	click(b)
	check(not n.Window:IsShown(), "the press: BagSmith's bags close")
	check(H.visiting == true, "a visit is on: BagSmith stands aside")
	check(counts(M) == "1/0/0/0", "BagSmith called none of the game's bag functions, and none of the game's show or hide code ran (" .. counts(M) .. ")")
	check(not CB:IsShown() and CB:GetParent() == ContainerFrameContainer, "the game's window is closed and back in its own place: closed unseen first, then moved")
	check(ContainerFrame3:GetParent() ~= H.parked and not ContainerFrame3:IsShown(), "its other bag frames too")
	check(not H:BlizzardBagsShown(), "none of Blizzard's bags is on the screen yet: opening them is the player's press")
	check(n.db.replaceBlizzardBags == saved and BagSmithDB.profiles.Default.replaceBlizzardBags ~= false, "'Open with the Bag Keybind' is as it was: nothing is saved")
	settle(); settle()
	check(H.visiting == true and not n.Window:IsShown() and counts(M) == "1/0/0/0", "frames later, nothing pressed: still standing aside, still nothing run")
	-- the press with the game's bags not counted open (BagSmith opened with /bs): the same, with nothing to close
	local n2, M2, V2, settle2 = boot({})
	n2.Window:Show(); settle2()
	click(V2.btnBlizzard); settle2()
	check(n2.Hooks.visiting and not n2.Window:IsShown() and counts(M2) == "0/0/0/0" and ContainerFrameCombinedBags:GetParent() == ContainerFrameContainer,
		"BagSmith opened with /bs: the same, nothing of the game's run (" .. counts(M2) .. ")")
	-- a frame of the game's that is on the screen already (its keyring, which BagSmith leaves to it) is left alone
	local n3, M3, V3, settle3 = boot({})
	n3.Window:Show(); settle3()
	ContainerFrame5:SetParent(ContainerFrameContainer); ContainerFrame5:Show()
	local hid = 0
	ContainerFrame5:SetScript("OnHide", function() hid = hid + 1 end)
	click(V3.btnBlizzard); settle3()
	check(ContainerFrame5:IsShown() and hid == 0, "a frame of the game's already on the screen is not touched")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0 and (n3.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The player's bag key opens Blizzard's bags; closing them brings BagSmith back
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({})
	local H, b, CB = n.Hooks, n.Window.main.btnBlizzard, ContainerFrameCombinedBags
	bagKey(M); settle()
	click(b); settle()
	bagKey(M); settle()
	check(CB:IsVisible() and H:BlizzardBagsShown(), "the bag key: Blizzard's bags open, on the screen")
	check(counts(M) == "2/0/1/0", "opened by the game, its own show code run by its own opening (" .. counts(M) .. ")")
	check(not n.Window:IsShown() and H.visiting, "BagSmith stays aside")
	bagKey(M)
	check(not CB:IsShown() and counts(M) == "2/1/1/1", "the bag key again: the game closes them (" .. counts(M) .. ")")
	check(not n.Window:IsShown(), "and that press doesn't open BagSmith as well")
	settle()
	check(H.visiting == false, "a moment later the visit is over")
	check(CB:GetParent() == H.parked and ContainerFrame3:GetParent() == H.parked, "the game's closed frames wait under BagSmith's hidden frame again")
	check(counts(M) == "2/1/1/1", "moved while closed: nothing of the game's run (" .. counts(M) .. ")")
	bagKey(M); settle()
	check(n.Window:IsShown() and not CB:IsVisible(), "the next press of the bag key opens BagSmith's bags, as ever")
	bagKey(M); settle()
	check(not n.Window:IsShown(), "and the one after closes them")
	-- closed another way (Escape, their X: the game hides its own window)
	n.Window:Show(); settle()
	click(b); settle(); bagKey(M); settle()
	check(H.visiting and CB:IsVisible(), "(a second visit)")
	CB:Hide(); settle()
	check(H.visiting == false and CB:GetParent() == H.parked and not n.Window:IsShown(), "closed with Escape or their X: over, BagSmith shut until asked for")
	-- a visit can't end before Blizzard's bags have been open: however long the player waits
	n.Window:Show(); settle()
	click(b)
	for _ = 1, 20 do settle() end
	check(H.visiting == true, "nothing pressed for a long while: still a visit")
	-- a vendor opens the game's own bags then, not BagSmith's
	M.fire("MERCHANT_SHOW"); OpenAllBags(MerchantFrame); settle()
	check(H.visiting and not n.Window:IsShown() and CB:IsVisible(), "at a vendor during a visit: the game's bags, not BagSmith's")
	M.fire("MERCHANT_CLOSED"); CloseAllBags(MerchantFrame); settle()
	check(H.visiting == false and not n.Window:IsShown(), "leaving closes them, and the visit is over")
	-- with several of Blizzard's bags open, the visit lasts until the last one closes
	n.Window:Show(); settle()
	click(b); settle(); bagKey(M); settle()
	ContainerFrame2:Show(); H:WatchVisit()
	CB:Hide(); settle()
	check(H.visiting == true, "one of Blizzard's bags still open: still a visit")
	ContainerFrame2:Hide(); settle()
	check(H.visiting == false and ContainerFrame2:GetParent() == H.parked, "the last one closed: over")
	-- nothing about a visit is saved
	local saw = false
	local function walk(t, d) if d > 6 then return end for k, v in pairs(t) do if tostring(k):lower():find("visit") then saw = true end if type(v) == "table" then walk(v, d + 1) end end end
	walk(BagSmithDB, 0); walk(BagSmithCharDB, 0)
	check(not saw, "nothing about a visit is in the saved data: a reload always comes back to BagSmith")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. What the press says, with the bag key's name; and in combat
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({ pad = false })
	local H = n.Hooks
	check(H.VISIT_BEGUN == "BagSmith is standing aside. Press %s and Blizzard's bags will open. BagSmith is back when you close them.", "the chat line")
	check(H.VISIT_HINT == "Press %s for Blizzard's bags", "the line across the screen")
	check(H.VISIT_COMBAT == "BagSmith can't step aside in combat. Try again once combat ends." and n.CLEAN_IN_COMBAT == "Clean Up can't run in combat. Try again once combat ends.",
		"what it says in combat, as Clean Up says it")
	check(H.VISIT_FAILED == nil, "(no failed open to speak of any more: BagSmith opens nothing)")
	n.Window:Show(); settle()
	local at = #M.log + 1
	M.game.stuck = true
	click(V.btnBlizzard); settle()
	check(said(M, at):find("BagSmith is standing aside. Press your bag key (B) and Blizzard's bags will open. BagSmith is back when you close them.", 1, true) ~= nil,
		"the press says what to do next, in chat (" .. said(M, at) .. ")")
	local s = M.screen[#M.screen]
	check(#M.screen == 1 and s[1] == "Press your bag key (B) for Blizzard's bags" and math.abs(s[2] - 0.98) < 0.01 and math.abs(s[3] - 0.78) < 0.01, "and across the screen, in gold, for a gamepad's player with no chat in sight")
	-- the key's own name, where the game tells it: Toggle Backpack's leads, a bare function key never does
	local keys = function(action) if action == "TOGGLEBACKPACK" then return "F12" elseif action == "OPENALLBAGS" then return "TAB" end end
	local n2, M2, V2, settle2 = boot({ pad = false, keys = keys })
	n2.Window:Show(); settle2()
	local at2 = #M2.log + 1
	M2.game.stuck = true
	click(V2.btnBlizzard); settle2()
	local key = n2.KeyBinds:MainBagKey(n2.KeyBinds:BagKeys())
	check(key ~= nil and key ~= "F12" and n2.Hooks:BagKeyWords() == "your bag key (" .. key .. ")" and said(M2, at2):find("Press your bag key (" .. key .. ") and", 1, true) ~= nil,
		"the bag key by its own name, as Settings names it (" .. tostring(key) .. ")")
	-- no key at all on the bags
	local n3, M3, V3, settle3 = boot({ pad = false, keys = function() return nil end })
	n3.Window:Show(); settle3()
	local at3 = #M3.log + 1
	M3.game.stuck = true
	click(V3.btnBlizzard); settle3()
	check(n3.Hooks:BagKeyWords() == "your bag key" and said(M3, at3):find("Press your bag key and Blizzard's bags will open.", 1, true) ~= nil, "no key on the bags: it names none")
	-- in combat: refused, with its words, and nothing moved
	local n4, M4, V4, settle4 = boot({})
	bagKey(M4); settle4()
	M4.combat = true
	local at4 = #M4.log + 1
	click(V4.btnBlizzard); settle4()
	check(n4.Hooks.visiting == false and n4.Window:IsShown(), "in combat: nothing happens, BagSmith's bags stay open")
	check(said(M4, at4):find(n4.Hooks.VISIT_COMBAT, 1, true) ~= nil and #M4.screen == 0, "and chat says to try again once combat ends")
	check(ContainerFrameCombinedBags:GetParent() == n4.Hooks.parked and ContainerFrameCombinedBags:IsShown() and counts(M4) == "1/0/0/0", "the game's frames as they were (" .. counts(M4) .. ")")
	M4.combat = false; M4.fire("PLAYER_REGEN_ENABLED"); settle4()
	check(n4.Hooks.visiting == false and n4.Window:IsShown(), "after combat: nothing was left waiting")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0 and (n3.errors or 0) == 0 and (n4.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. BagSmith's bags opened during a visit
------------------------------------------------------------------------
do
	-- before Blizzard's bags are open: the visit is over at once
	for _, how in ipairs({ "toggle", "show", "direct", "bank" }) do
		local n, M, V, settle = boot({})
		local H = n.Hooks
		n.Window:Show(); settle()
		click(V.btnBlizzard); settle()
		check(H.visiting and not H:BlizzardBagsShown() and not n.Window:IsShown(), how .. ": (control) standing aside, Blizzard's bags not open yet")
		if how == "toggle" then n.Window:Toggle()
		elseif how == "show" then n.Window:Show()
		elseif how == "direct" then V:Show()
		else M.fire("BANKFRAME_OPENED") end
		check(n.Window:IsShown() and H.visiting == false, how .. ": BagSmith's bags open, and the visit is over at once")
		settle()
		check(ContainerFrameCombinedBags:GetParent() == H.parked and counts(M) == "0/0/0/0", how .. ": the game's frames parked again, nothing of the game's run (" .. counts(M) .. ")")
		bagKey(M); settle()
		check(not n.Window:IsShown(), how .. ": the bag key closes BagSmith's bags, as ever")
		check((n.errors or 0) == 0, how .. ": no errors")
	end
	-- while Blizzard's bags are on the screen: both stay. BagSmith never closes Blizzard's bags (that would run the
	-- game's closing under BagSmith's mark), and the visit lasts until the player closes them.
	local n, M, V, settle = boot({})
	local H, CB = n.Hooks, ContainerFrameCombinedBags
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle(); bagKey(M); settle()
	local before = counts(M)
	n.Window:Show(); settle()
	check(n.Window:IsShown() and CB:IsVisible() and H.visiting == true, "BagSmith's bags opened with Blizzard's on the screen: both stay, still a visit")
	check(counts(M) == before, "BagSmith closed nothing of the game's (" .. counts(M) .. ")")
	bagKey(M); settle()
	check(not CB:IsShown() and H.visiting == false and n.Window:IsShown(), "the bag key closes Blizzard's: the visit is over, BagSmith's bags still open")
	check(CB:GetParent() == H.parked, "the game's frames parked again")
	bagKey(M); settle()
	check(not n.Window:IsShown(), "and the bag key is BagSmith's again")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. Combat during a visit
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({})
	local H, CB = n.Hooks, ContainerFrameCombinedBags
	n.Window:Show(); settle()
	click(V.btnBlizzard); settle(); bagKey(M); settle()
	M.combat = true
	bagKey(M); settle()
	check(not CB:IsShown() and H.visiting == true and CB:GetParent() ~= H.parked, "Blizzard's bags closed in combat: still a visit (their frames can't be moved in combat)")
	bagKey(M); settle()
	check(CB:IsVisible() and not n.Window:IsShown(), "the bag key in that combat still opens Blizzard's bags")
	bagKey(M); settle()
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(H.visiting == false and CB:GetParent() == H.parked, "combat over: the visit is over, the frames parked")
	bagKey(M); settle()
	check(n.Window:IsShown(), "and the bag key opens BagSmith again")
	-- BagSmith's bags opened in combat during a visit, Blizzard's closed: over once combat ends (with a gamepad BagSmith's
	-- bags can't open in combat at all, so this is the keyboard's, the click having brought nothing onto the screen)
	n, M, V, settle = boot({ pad = false })
	H, CB = n.Hooks, ContainerFrameCombinedBags
	n.Window:Show(); settle()
	M.game.stuck = true
	click(V.btnBlizzard); settle()
	M.combat = true
	n.Window:Show(); settle()
	check(n.Window:IsShown() and H.visiting == true, "BagSmith's bags opened in combat while standing aside: open, the visit waiting for combat's end")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); settle()
	check(H.visiting == false and CB:GetParent() == H.parked and n.Window:IsShown(), "combat over: no visit, the frames parked, BagSmith's bags still open")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 6. With a gamepad
------------------------------------------------------------------------
do
	local n, M, V, settle, pad = boot({ pad = true, layout = true, prof = { autoOpenBank = false, replaceBank = true } })
	local C, H, CB = n.Controller, n.Hooks, ContainerFrameCombinedBags
	local FCM = GamepadMode.FrameControlsManager
	n.Window:Show(); settle()
	local found = false
	for _, row in ipairs(C:TopRows(V)) do for _, e in ipairs(row) do if e.b == V.btnBlizzard then found = true end end end
	check(found, "the gamepad reaches the button with the title row's others")
	local calls = #pad.calls
	click(V.btnBlizzard); settle()
	check(H.visiting and not n.Window:IsShown() and counts(M) == "0/0/0/0", "pressed with a gamepad: BagSmith steps aside, nothing of the game's run")
	local function listed() for _, f in ipairs(pad.shown) do if f == CB then return true end end return false end
	local touched = false
	for i = calls + 1, #pad.calls do if tostring(pad.calls[i]):find("ContainerFrameCombinedBags", 1, true) then touched = true end end
	check(not touched, "and BagSmith told the game's frame manager nothing about the game's bag window")
	-- the player's own press opens Blizzard's bags; the game hands its own window to the gamepad
	bagKey(M); FCM:FrameShown(CB); settle()
	check(listed() and CB:IsVisible(), "(the game's bags open, on the gamepad's list by the game's own doing)")
	-- BagSmith's bank window beside them (Auto-Open at the Bank off): Blizzard's bag window keeps the gamepad
	M.fire("BANKFRAME_OPENED"); settle()
	check(H.visiting and n.Window.bank:IsShown() and not n.Window:IsShown() and listed(), "BagSmith's bank window opens beside them: Blizzard's bag window keeps the gamepad")
	M.fire("BANKFRAME_CLOSED"); settle()
	-- B closes them (the game's own closing), and the visit ends: beta1's report was a refused call right here
	bagKey(M); FCM:FrameHidden(CB); settle()
	check(H.visiting == false and CB:GetParent() == H.parked, "closed by the player: the visit over, the frames parked")
	bagKey(M); settle()
	check(n.Window:IsShown(), "BagSmith's bags open on the bag key again")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. The words and the build
------------------------------------------------------------------------
do
	local n, M, V, settle = boot({ seen = "2.6.0" })
	local View, WN = n.View, n.WhatsNew
	check(View.BLIZZARD_BAGS == "Blizzard's Bags", "the button's name, as it was")
	check(View.BLIZZARD_BAGS_SUB == "Click, then press your bag key to open Blizzard's bags. BagSmith is back when you close them."   -- (by design since 2.6.1-beta3: Shweep, "use the recommended tooltip")
		and V.btnBlizzard.tipSub() == View.BLIZZARD_BAGS_SUB, "its tooltip says the bag key opens them")   -- (the mouse on it, the Controller UI on: still two steps)
	-- (by design since 2.7.0-beta1: there is no 2.6.1; its card's words are 2.7's now, checked in the 2.7 set)
	local e = (function(W) for _, x in ipairs(W.ENTRIES) do if x.v == "2.7.0" then return x end end return { items = {} } end)(WN)   -- (by design since 2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch": 2.7.2's card is the first entry now, an update under 2.7's tab; 2.7's own is found by its version)
	check(e.v == "2.7.0" and #e.items == 6 and e.opens == nil, "the newest card is 2.7's: six items, opening by itself as a new release does")   -- (by design since 2.7.0-beta8: Shweep, "yes can fold 4 into 3" and "keep the new ones": hiding the button is the button's own last sentence, and three items follow it; six in all)
	local all = table.concat(e.items, " ") .. " " .. e.note
	check(not all:find("\226\128\148", 1, true) and not all:find("add%-on") and not all:find("in a fight", 1, true) and not all:find("Gamepad", 1, true), "in the words players know")
	local panel = readAll("BagSmith/Frames/SettingsPanel.lua")
	check(panel:find([[self:Check("hideBlizzBagsBtn", "Hide the Blizzard's Bags Button", "Hides the 'Blizzard's Bags' button at the top right of your bags.")]], 1, true) ~= nil,
		"the setting's help is plain: it names the button and where it is (Shweep: \"the setting description is hard to understand for this\")")
	-- the icon: the W a shade darker than the infinity across it (Shweep: "ever so slightly make the W darker, like 5% keep
	-- the infinity brighter"), so under any tint the W comes out that much darker. Grey everywhere (a tint is still the color).
	local function levels(path)
		local d = readAll(path)
		local w, h = d:byte(13) + d:byte(14) * 256, d:byte(15) + d:byte(16) * 256
		local i, n, seen, grey, lo, hi = 19, 0, {}, true, 255, 0
		while n < w * h do
			local head = d:byte(i); i = i + 1
			local count = head % 128 + 1
			local packets = head >= 128 and 1 or count
			for _ = 1, packets do
				local b, g, r, a = d:byte(i, i + 3); i = i + 4
				if a == 255 then seen[r] = true; lo, hi = math.min(lo, r), math.max(hi, r) end
				if a > 0 and (r ~= g or g ~= b) then grey = false end
			end
			n = n + count
		end
		return seen, grey, lo, hi
	end
	for _, file in ipairs({ "ui-blizzard-bags.tga", "ui-blizzard-bags-large.tga" }) do
		local seen, grey, lo, hi = levels("BagSmith/Media/" .. file)
		check(grey and seen[217] and seen[255] and lo == 217 and hi == 255, file .. ": the W at 85% (217), the infinity at full (255), nothing darker (" .. lo .. " to " .. hi .. ")")   -- (by design since 2.7.0-beta1: Shweep, shown 95, 90 and 85, "85%")
	end
	local log = readAll("BagSmith/CHANGELOG.md")
	local sec = log:sub((log:sub(1, 9) == "## 2.7.0\n" and 1) or ((log:find("\n## 2.7.0\n", 1, true) or 0) + 1), (log:find("\n## 2.6.0\n", 1, true)))   -- (by design since 2.7.1-beta2: 2.7.0's own section, from its heading; a patch's section now sits above it with headings and words of its own)   -- (the newest section: 2.7.0's, by design since 2.7.0-beta1)
	local flat = sec:gsub("\n  ", " ")
	check((log:sub(1, 9) == "## 2.7.0\n" or log:find("\n## 2.7.0\n", 1, true) ~= nil) and flat:find("Click it and Blizzard's own bags open this once, for the few things only they can do", 1, true) ~= nil,   -- (by design since 2.7.0-beta1: one press again; under 2.7.0)   -- (by design since 2.7.1-beta1: a later patch's beta counts as later, and a patch's section sits above 2.7.0's in the changelog)
		"the changelog's line for the button says the one press")
	check(flat:find("'Open with the Bag Keybind' stays just as you set it. It can't be used in combat.", 1, true) ~= nil, "and the rest as it was")
	for line in sec:gmatch("[^\n]+") do if #line > 116 then check(false, "a changelog line too long: " .. line) end end
	check(not sec:find("\226\128\148", 1, true) and not sec:find("add%-on") and not sec:find("in a fight", 1, true), "in the words players know")
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("\n## Version: 2%.6%.1%-beta[2-9]") or toc:find("\n## Version: 2%.6%.1%-beta%d%d") or toc:find("\n## Version: 2%.6%.[1-9]%d*\n") or toc:find("## Version: 2%.[7-9]") or toc:find("## Version: [3-9]%."), "the version: 2.6.1-beta2 or later")
	-- BagSmith calls none of the game's bag functions: its hooks file only listens, as its header says again
	local hooks = readAll("BagSmith/Core/Hooks.lua")
	local code = hooks:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", "")
	local called = {}
	for _, fn in ipairs({ "OpenAllBags", "CloseAllBags", "ToggleAllBags", "OpenBackpack", "CloseBackpack", "ToggleBackpack", "OpenBag", "CloseBag", "ToggleBag" }) do
		for _ in code:gmatch("[^%w_\"]" .. fn .. "%s*%(") do called[#called + 1] = fn end
		if code:find("pcall%(%s*" .. fn .. "[%s,%)]") then called[#called + 1] = "pcall " .. fn end
	end
	-- (by design since 2.7.0-beta1) one call, and only one: OpenAllBags in the button's click, only with the Controller UI off
	local _, times = code:gsub("pcall%(%s*OpenAllBags%s*%)", "")
	-- (by design since 2.7.2-beta5, Shweep's report of the bag key stuck on Blizzard's bags after the button: in that same click, with the Controller UI off, the game's OpenBackpack is called instead of its OpenAllBags where the player's bag key would not close everything OpenAllBags opens; still nowhere else)
	local _, backs = code:gsub("pcall%(%s*OpenBackpack%s*%)", "")
	check(#called == 2 and called[1] == "pcall OpenAllBags" and called[2] == "pcall OpenBackpack" and times == 1 and backs == 1, "Core/Hooks.lua calls two of the game's bag functions, once each: OpenAllBags or OpenBackpack (" .. table.concat(called, ", ") .. "; " .. times .. " and " .. backs .. " time(s))")
	check(code:find("if not padOn%(%) and type%(OpenAllBags%) == \"function\" then%s+self.openedThem = true[^\n]*%s+local which, what = self:VisitOpener%(%)[^\n]*%s+local ok, err%s+if which == \"OpenBackpack\" then ok, err = pcall%(OpenBackpack%) else ok, err = pcall%(OpenAllBags%) end") ~= nil,
		"and only in the button's click with the Controller UI off")
	check(hooks:find("without calling any of Blizzard's bag\n\tfunctions ourselves", 1, true) ~= nil and hooks:find("with one exception, Shweep's: a click on that button\n\twith the Controller UI off", 1, true) ~= nil, "and its header says so")
	check((n.errors or 0) == 0, "no errors")
end
