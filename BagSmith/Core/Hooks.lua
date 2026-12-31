--[[
	BagSmith - Core/Hooks.lua
	Makes the B key, the bag bar and merchant/bank auto-open show BagSmith
	instead of Blizzard's bags, without calling any of Blizzard's bag
	functions ourselves. Only post-hooks (hooksecurefunc) are used, which
	is the approach Bagnon has used for years without taint.
	(2.6.1-beta2: that holds for the bags window's Blizzard's Bags button
	too. beta1 opened Blizzard's bags itself for it, and the game refused
	what they then did as BagSmith's doing: Hooks:VisitBlizzardBags, below.)
	(2.7.0-beta1 made one exception: a click on that button with the
	Controller UI off opened them with the game's OpenAllBags, in that
	click. 2.7.3-beta1 took it back out: the marks that call left on the
	game's bag setup reached every item right-click after a bank visit, and
	the game refused protected item uses until a /reload. The click is one
	press still: a secure button presses the game's own bag bar buttons.)

	Blizzard's individual bag frames are parked on a hidden parent when they
	are assigned a bag we manage, and the combined-bags CVar is turned off so
	the combined frame never appears for those bags.
--]]

local ADDON, ns = ...
local L = ns.L

local Hooks = {}
ns.Hooks = Hooks

local parked = CreateFrame("Frame", nil, UIParent)
parked:Hide()
Hooks.parked = parked   -- (read by the controller probe, to name this frame in its report)
local originalParent = ContainerFrameContainer or UIParent

-- The bags BagSmith stands in for, whatever the setting says. (1.10.1-beta1: split from managed, so Settings can
-- tell which of the game's bag keys open BagSmith.)
local function covers(bag)
	for _, b in ipairs(ns.ALL_BAGS) do
		-- (1.7.5-beta1) Forever's keyring (-1) stays Blizzard's: its keyring button opens Blizzard's keyring window,
		-- as it did when -1 was taken for the bank. The keys also show in BagSmith's bags, in Keys.
		if b == bag and b ~= ns.BANK and not (ns.KEYRING_WAS_BANK and b == ns.KEYRING_WAS_BANK) then return true end
	end
	return false
end
Hooks.Covers = covers
local function managed(bag)
	if not ns.db or not ns.db.replaceBlizzardBags then return false end
	if Hooks.visiting then return false end   -- (2.6.1-beta1) a visit to Blizzard's bags: BagSmith stands aside for it
	return covers(bag)
end

function Hooks:Install()
	if self.installed then return end
	self.installed = true

	-- Park Blizzard's bag frames whenever they are (re)assigned one of our bags.
	-- (2.5.0-beta8, from an audit of a tester's controller report) A closed frame is parked ahead of time (Hooks:ApplyReplace,
	-- at the start and on the setting), so when the game opens it for one of BagSmith's bags it's never seen: it shows and
	-- hides without its own show or hide code running. Parking a frame the game had just shown, from inside the game's own
	-- opening, ran the game's hide code (ContainerFrame_OnHide) under BagSmith's mark. Only a frame open before BagSmith
	-- stood in is still moved while shown; one opened for a bag BagSmith leaves to the game (the keyring) comes out to be
	-- seen, and goes back once it closes (parkOnClose).
	local function onAssigned(f, bag)
		if not f:IsShown() then return Hooks:ParkClosed(f) end
		if managed(bag) then
			if f:GetParent() ~= parked then f:SetParent(parked) end
		elseif f:GetParent() == parked then
			f:SetParent(originalParent)
			Hooks:ParkOnClose(f)
		end
	end
	-- Never hooksecurefunc a method on a Blizzard frame object: on this client
	-- that breaks the method (SetID and SetBagID both ended up nil). Hook the
	-- global functions that assign and lay out the bag frames instead.
	local function parkAll()
		for i = 1, (NUM_CONTAINER_FRAMES or 13) do
			local f = _G["ContainerFrame" .. i]
			if f and f.GetID then onAssigned(f, f:GetID()) end
		end
		-- Blizzard's "One Bag" window is assigned the backpack, so it parks too.
		if ContainerFrameCombinedBags and ContainerFrameCombinedBags.GetID then
			onAssigned(ContainerFrameCombinedBags, ContainerFrameCombinedBags:GetID())
		end
	end
	if type(ContainerFrame_GenerateFrame) == "function" then
		hooksecurefunc("ContainerFrame_GenerateFrame", function(frame, size, id) onAssigned(frame, id) end)
	end
	if type(UpdateContainerFrameAnchors) == "function" then
		hooksecurefunc("UpdateContainerFrameAnchors", parkAll)
	end
	if type(ContainerFrame_GenerateFrame) ~= "function" and type(UpdateContainerFrameAnchors) ~= "function" then
		ns:Debug("No global bag-frame functions to hook; Blizzard bags will not be parked")
	end

	-- The bag key. One press makes Blizzard run a chain of bag functions
	-- (ToggleAllBags calls ToggleBackpack or Open/CloseAllBags inside it), and
	-- BagSmith hears each one, innermost first. One press must be one toggle.
	-- The first hook in a chain that actually changes BagSmith's window
	-- handles the press; the rest of that chain is ignored. An inner open or
	-- close that would change nothing (BagSmith and Blizzard can disagree
	-- about whether the bags are open, after the game menu closes them
	-- directly) does not count, so the outer toggle still acts. A chain ends
	-- at the next frame.
	-- This replaced skipping calls whose call stack mentioned certain names
	-- ("Manager", "ToggleAllBags"): after the game menu, a real key press
	-- could match and be ignored while Blizzard still played its bag sound
	-- (player report: the first press after the game menu did nothing).
	local handled = false
	-- (1.10.1-beta2) BagSmith's window is open because one of the game's windows opened (a vendor, the mail, a trade,
	-- the auction house, a bank): it closes with that window. False for bags the player opened, and again whenever
	-- the window closes, however it closes.
	local autoOpened = false
	-- What the window was before this frame's first bag call acted: open or shut, and opened for a window or not.
	local frameWasOpen, frameWasAuto
	-- The rest of this frame's bag calls belong to what was just handled.
	local function settle(wasOpen, wasAuto)
		if not handled then frameWasOpen, frameWasAuto = wasOpen, wasAuto end
		handled = true
		C_Timer.After(0, function() handled = false; frameWasOpen, frameWasAuto = nil, nil end)
	end
	-- (2.5.1) the game's own bag frame whose OpenAllBags(itself) opened BagSmith, as the game remembers its
	-- FRAME_THAT_OPENED_BAGS (hook("CloseAllBags"), below)
	local openedBy
	ns:OnSignal("MAIN_HIDDEN", function() autoOpened = false; openedBy = nil end)
	-- (2.5.0-beta1) for controller support (Core/Controller.lua): bags opened for a window don't take the controller's focus
	function ns:BagsAutoOpened() return autoOpened end
	-- (1.11.0-beta2, Shweep: "auto open with, and then list out all the places that BagSmith auto opens when you go
	-- to and default them all to true", the lighter form) Each place BagSmith opens the bags at has its own switch
	-- (Settings > Automations), and the game's window for each is known by name, so that window's OpenAllBags and
	-- CloseAllBags can be told from another's. A window not listed here is followed as it always was.
	local PLACE_SETTING = { vendor = "autoOpenVendor", mail = "autoOpenMail", trade = "autoOpenTrade", ah = "autoOpenAH", bank = "autoOpenBank", guildbank = "autoOpenGuildBank" }
	local WINDOW_PLACE = { MerchantFrame = "vendor", MailFrame = "mail", TradeFrame = "trade", AuctionHouseFrame = "ah", AuctionFrame = "ah", BankFrame = "bank", GuildBankFrame = "guildbank" }
	local function opensAt(place) return not place or not PLACE_SETTING[place] or ns.db[PLACE_SETTING[place]] ~= false end
	local function placeOf(frame)
		if type(frame) ~= "table" or type(frame.GetName) ~= "function" then return nil end
		local ok, name = pcall(frame.GetName, frame)
		return ok and type(name) == "string" and WINDOW_PLACE[name] or nil
	end
	Hooks.OpensAt, Hooks.PlaceOf = opensAt, placeOf
	local function stackSummary()
		local names = {}
		for name in tostring(debugstack and debugstack() or ""):gmatch("in function [`'<]([^'>]+)") do
			if not name:find("BagSmith") then names[#names + 1] = name end
			if #names >= 4 then break end
		end
		return table.concat(names, " < ")
	end
	-- opener (1.10.1-beta1): the call came from one of the game's own windows asking for the bags (a vendor, the
	-- mail, a trade, the auction house: OpenAllBags(thatWindow)). The bags end open for it, whatever a toggle inside
	-- the same call did to BagSmith's window a moment before: when the game believes its own bags are shut, its
	-- OpenAllBags runs ToggleBackpack and ToggleBag, and BagSmith hears those first. The bag key's own OpenAllBags
	-- names no window, so the first press after the game menu still acts as it did.
	-- (1.10.1-beta2, Shweep: "keep it as it is but add a setting default (true) for that so players can turn it off")
	-- A window's CloseAllBags(thatWindow) closes BagSmith whether BagSmith opened for it or the player had the bags
	-- open already: as it always has, now behind Auto-Close Bags I Opened (on). Off, it only closes bags that opened
	-- for a window (autoOpened), which is the game's own rule for its bags. The bag key, Escape and the X never ask.
	-- (1.11.0-beta2) place: which of the listed places the window is, when it is one. With Auto-Open off there, its
	-- OpenAllBags opens nothing: bags that were shut stay shut (and are shut again if the game's own toggle, inside
	-- that call, had just opened them), while bags the player had open are put back as they were. And leaving follows
	-- the "when I leave" choice: Always Close, Close If Auto-Opened (1.10.1's switch, off), or Never Close.
	local function request(call, kind, bag, opener, place)
		if not managed(bag or ns.BACKPACK) then return end
		local before, wasAuto = ns.Window:IsShown(), autoOpened
		local leaving = ns.db.closeOnLeave
		local outcome
		if opener and kind == "open" and not before then
			local restoring = handled and frameWasOpen   -- this frame's toggle had just shut bags that were open
			if restoring or opensAt(place) then
				ns.Window:Show()
				-- open for that window, unless they were the player's own bags: those are his again
				if restoring then autoOpened = frameWasAuto and true or false else autoOpened = true end
				outcome = "opened for the game's window"
			else
				outcome = "left shut (Auto-Open is off for this window)"
			end
			settle(before, wasAuto)
		elseif opener and kind == "close" and before and (leaving == "never" or (leaving == "auto" and not autoOpened)) then
			outcome = leaving == "never" and "left open (When I Leave is Never Close)" or "left open (bags you opened yourself)"
			autoOpened = false   -- (left open: they are the player's from here)
		elseif handled then
			outcome = "ignored (this press is already handled)"
			-- the game's toggle inside a window's OpenAllBags opened BagSmith in this frame: open for that window, or,
			-- with Auto-Open off there, shut again
			if opener and kind == "open" and before and frameWasOpen == false then
				if opensAt(place) then autoOpened = true
				else ns.Window:Hide(); outcome = "shut again (Auto-Open is off for this window)" end
			end
		else
			if kind == "toggle" then ns.Window:Toggle()
			elseif kind == "open" and not before then ns.Window:Show()
			elseif kind == "close" and before then ns.Window:Hide() end
			if ns.Window:IsShown() ~= before then
				settle(before, wasAuto)
				outcome = "acted"
			else
				outcome = "no change"
			end
		end
		if ns.db and ns.db.debug then
			ns:Debug("Bag key: %s %s; window %s -> %s (called from: %s)", call, outcome,
				before and "open" or "closed", ns.Window:IsShown() and "open" or "closed", stackSummary())
		end
	end
	Hooks.Request = request   -- for the tests

	local function hook(name, fn)
		if type(_G[name]) == "function" then hooksecurefunc(name, fn) else ns:Debug("No global %s to hook", name) end
	end
	hook("ToggleAllBags", function() request("ToggleAllBags", "toggle") end)
	hook("ToggleBackpack", function() request("ToggleBackpack", "toggle") end)
	hook("ToggleBag", function(bag) request("ToggleBag", "toggle", bag) end)
	-- The Controller UI's bag action (the HUD radial) calls ToggleBackpack_Combined
	-- directly, and in that style ToggleAllBags calls it too, so this hook sits
	-- inside the same one-press chain: the innermost hook acts and the outer
	-- one is ignored. Opening is refused when Blizzard itself would refuse it
	-- (ContainerFrame_AllowedToOpenBags: the bags-disabled game rule, no
	-- fullscreen frame, panels closed); closing is never refused.
	hook("ToggleBackpack_Combined", function()
		if not ns.Window:IsShown() and type(ContainerFrame_AllowedToOpenBags) == "function" then
			local ok, allowed = pcall(ContainerFrame_AllowedToOpenBags)
			if ok and not allowed then
				if ns.db and ns.db.debug then ns:Debug("Bag key: ToggleBackpack_Combined refused (Blizzard would not open the bags)") end
				return
			end
		end
		request("ToggleBackpack_Combined", "toggle")
	end)
	-- (2.5.1) One of the game's own bag frames (the combined bags, ContainerFrame1 and on), by its name.
	local function gameBagFrame(frame)
		if type(frame) ~= "table" or type(frame.GetName) ~= "function" then return nil end
		local ok, name = pcall(frame.GetName, frame)
		return (ok and type(name) == "string" and name:find("^ContainerFrame")) and name or nil
	end
	-- Direct calls: cinematics, vehicles, the game menu (CloseAllWindows).
	hook("OpenAllBags", function(frame)
		local shut = not ns.Window:IsShown() or (handled and frameWasOpen == false)   -- (or opened by this call's toggle)
		request("OpenAllBags", "open", nil, frame ~= nil, placeOf(frame))
		local bagFrame = gameBagFrame(frame)
		if bagFrame and shut and ns.Window:IsShown() and not openedBy then openedBy = bagFrame end   -- (2.5.1)
	end)
	-- (1.11.0-beta3, Shweep in game: "Never close doesn't seem to work at a mailbox, worked at vendor though") The
	-- vendor, the bank and the auction house close the bags naming themselves; the mail window's close names no window,
	-- which is the call Escape and the game menu make, so BagSmith took it for one of those and closed whatever When I
	-- Leave said. A close with no window that comes as the mail window goes (mailLeaving, below) is the mailbox's.
	-- (1.11.0-beta4, Shweep's /bs debug and call stack on Forever: "CloseAllBags acted; window open -> closed", then
	-- "CloseAllBags (the mail window's) ignored") The game's hide function for the mailbox runs twice, one inside the
	-- other: hiding the mail window ends the visit from the window's own OnHide, which runs the hide function again,
	-- and that inner run closes the bags before anything BagSmith hooked onto the window's hide has been told. So the
	-- mark is the visit itself, from MAIL_SHOW on: a close that names no window is the mailbox's when it comes during
	-- the visit with the mail window no longer showing, or just after the visit ends. While the window still shows,
	-- such a close is Escape, the game menu or the bag key, as anywhere; and with no mail window to ask (a client
	-- that has none by that name), only the moment after the visit counts, as in beta3.
	local mailLeaving, mailOpen
	local function mailShowing()
		local f = _G.MailFrame
		if type(f) ~= "table" or type(f.IsShown) ~= "function" then return nil end
		local ok, shown = pcall(f.IsShown, f)
		return (ok and shown) and true or false
	end
	-- (2.5.1, players' reports on 2.5.0, "bags autoclosing on them", and Shweep's /bs debug with a gamepad: "CloseAllBags
	-- acted; window open -> closed (called from: CloseAllBags < ...ContainerFrame.lua:588)") In gamepad mode the game's
	-- own combined bags call CloseAllBags(themselves) on every CURRENT_SPELL_CAST_CHANGED (a cast starting, stopping or
	-- changing) unless a spell waits for an item, from ContainerFrame_OnEvent (line 588). By the game's own rule that
	-- closes nothing unless that frame opened the bags; BagSmith closed on it, so casting or using an item closed the bags.
	-- Now a close from one of the game's bag frames acts only if that frame opened BagSmith (OpenAllBags(itself): a spell
	-- waiting for an item to target), as the game does. Every other close is as it was.
	hook("CloseAllBags", function(frame)
		local bagFrame = gameBagFrame(frame)
		if bagFrame and bagFrame ~= openedBy then
			if ns.db and ns.db.debug then
				ns:Debug("Bag key: CloseAllBags ignored: the game's own bags (%s) didn't open them; window %s", bagFrame, ns.Window:IsShown() and "open" or "closed")
			end
			return
		end
		if frame == nil and (mailLeaving or (mailOpen and mailShowing() == false)) then
			return request("CloseAllBags (the mail window's)", "close", nil, true, "mail")
		end
		request("CloseAllBags", "close", nil, frame ~= nil, placeOf(frame))
	end)

	-- Blizzard opens the bags for you at merchants, mail, trade and the bank.
	-- Those paths run OpenAllBags inside other calls, so instead of hooking
	-- them (which double-fires with ToggleAllBags) we listen to the events.
	-- (1.10.1-beta1, a player's report: no bags at a vendor, though the bag key opened BagSmith; his /bs debug read
	-- "ToggleBag acted; window open -> closed", called from the vendor window's OpenAllBags) Where BagSmith hears
	-- the event before the game's window has opened its own bags, the game's OpenAllBags came next, toggled the
	-- backpack, and BagSmith took that toggle as a press of the bag key and shut the window it had just opened. So
	-- the game's bag calls for the rest of this frame are not presses: BagSmith is open for the window, or was
	-- already. (A window that shows a frame or more later is covered by "opener" in request, above.)
	-- (1.11.0-beta2) place: with Auto-Open off for it, nothing opens; the frame is settled all the same, so the game's
	-- own toggle for that window doesn't open the bags either. And with When I Leave on Never Close, nothing closes.
	-- (1.11.0-beta3, Shweep: "1", Always Close closes at every place) Leaving follows When I Leave here too: Always
	-- Close closes the bags whether they opened for the place or were open already, Close If Auto-Opened only the
	-- first, Never Close neither. Before, bags the player already had open were only closed where the game's own
	-- window did it (a vendor, the mailbox, the bank, the auction house), so after a trade or the guild bank, which
	-- BagSmith follows by itself, they stayed open under Always Close. A place is left once for each visit: the game
	-- sends some of these events twice, and some with no visit before them.
	local visiting = {}
	local function autoShow(place)
		if not managed(ns.BACKPACK) then return end
		if place then visiting[place] = true end
		local before, wasAuto = ns.Window:IsShown(), autoOpened
		if not before and opensAt(place) then ns.Window:Show(); autoOpened = true end
		settle(before, wasAuto)
	end
	local function autoHide(place)
		if place then
			if not visiting[place] then return end
			visiting[place] = nil
		end
		if managed(ns.BACKPACK) and ns.Window:IsShown() then
			local leaving = ns.db.closeOnLeave
			if leaving == "always" or (leaving ~= "never" and autoOpened) then ns.Window:Hide() end
		end
		autoOpened = false
	end
	-- (1.10.1-beta2) The bank opens the bags from Window.lua (BANK_OPENED), and on Forever the game's bank window asks
	-- for them too: the same care as autoShow. Bags still open a frame after the bank has closed were not closed with
	-- it, so they are the player's from then on, as they always were.
	-- (1.11.0-beta2) opened: whether the bank did open them (Auto-Open at the Bank)
	function Hooks.OpenedFor(wasShut, opened)
		if not managed(ns.BACKPACK) then return end
		visiting.bank = true
		local wasAuto = autoOpened
		if wasShut and opened ~= false then autoOpened = true end
		settle(not wasShut, wasAuto)
	end
	-- (1.11.0-beta3) the bank closing follows When I Leave like the rest (on Forever the game's bank window had
	-- already closed them under Always Close; a bank that asks the game for nothing now does the same)
	ns:OnSignal("BANK_CLOSED", function() autoHide("bank") end)
	Hooks.AutoOpened = function() return autoOpened end   -- for the tests
	for ev, place in pairs({ MERCHANT_SHOW = "vendor", MAIL_SHOW = "mail", TRADE_SHOW = "trade", AUCTION_HOUSE_SHOW = "ah" }) do
		ns:On(ev, function() autoShow(place) end)
	end
	for ev, place in pairs({ MERCHANT_CLOSED = "vendor", MAIL_CLOSED = "mail", TRADE_CLOSED = "trade", AUCTION_HOUSE_CLOSED = "ah" }) do
		ns:On(ev, function() autoHide(place) end)
	end
	-- (1.11.0-beta3) The mail window going: its own hide (which comes just before its close of the bags, in the same
	-- call) and the game's MAIL_CLOSED. For a moment after either, a close that names no window is the mailbox's; a new
	-- visit ends it at once. The window is the game's own and may load after BagSmith: followed when it is first seen.
	local function mailGoing()
		local token = {}
		mailLeaving = token
		C_Timer.After(0.5, function() if mailLeaving == token then mailLeaving = nil end end)
	end
	local function followMail()
		local f = _G.MailFrame
		if type(f) ~= "table" or not f.HookScript or Hooks.mailFollowed then return end
		Hooks.mailFollowed = true
		f:HookScript("OnHide", function() mailOpen = false; if managed(ns.BACKPACK) then mailGoing() end end)
	end
	Hooks.FollowMail = followMail   -- for the tests
	followMail()
	ns:On("MAIL_SHOW", function() mailLeaving = nil; mailOpen = managed(ns.BACKPACK) and true or false; followMail() end)
	ns:On("MAIL_CLOSED", function() mailOpen = false; if managed(ns.BACKPACK) then mailGoing() end end)
	Hooks.MailLeaving = function() return mailLeaving ~= nil end   -- for the tests
	Hooks.MailOpen = function() return mailOpen == true end

	-- (1.8.0-beta23, Shweep, after FlareUI's notes) The guild bank: Forever doesn't open the bags with it, as it does at a
	-- vendor. BagSmith follows its window (Blizzard's, loaded on demand) the way it follows a vendor: shown, the bags
	-- open; closed, they close again, unless they were open already. The window rather than an event: its events differ
	-- between clients, and this is how FlareUI does it on Forever.
	local function followGuildBank()
		local f = _G.GuildBankFrame
		if type(f) ~= "table" or not f.HookScript or Hooks.guildBankFollowed then return end
		Hooks.guildBankFollowed = true
		-- Auto Travel Mode first (Window.lua), so the bags open full
		f:HookScript("OnShow", function() ns:Fire("GUILD_BANK_OPENED"); autoShow("guildbank") end)
		f:HookScript("OnHide", function() autoHide("guildbank"); ns:Fire("GUILD_BANK_CLOSED") end)
	end
	Hooks.FollowGuildBank = followGuildBank   -- for the tests
	local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
	if type(loaded) == "function" and loaded("Blizzard_GuildBankUI") then followGuildBank() end
	ns:On("ADDON_LOADED", function(name) if name == "Blizzard_GuildBankUI" then followGuildBank() end end)

end

-- (2.5.0-beta8) While BagSmith stands in for the bags, a closed Blizzard bag frame waits parked; otherwise it waits in
-- its own place. A closed frame moves without showing or hiding, so none of the game's own code runs.
local function replacing() return ns.db and ns.db.replaceBlizzardBags and not Hooks.visiting and true or false end
function Hooks:ParkClosed(f)
	if f:IsShown() or InCombatLockdown() then return end
	if replacing() then
		if f:GetParent() ~= parked then f:SetParent(parked) end
	elseif f:GetParent() == parked then
		f:SetParent(originalParent)
	end
end
-- A frame brought out for a bag BagSmith leaves to the game (the keyring) goes back once it closes (itself, not its
-- whole window going away: then it's still open).
local parkOnClose = setmetatable({}, { __mode = "k" })
function Hooks:ParkOnClose(f)
	if parkOnClose[f] or not f.HookScript then return end
	parkOnClose[f] = true
	f:HookScript("OnHide", function(fr) if not fr:IsShown() then Hooks:ParkClosed(fr) end end)
end
-- Re-evaluate every Blizzard bag frame against the current setting, so the
-- "open with keybind" toggle takes effect immediately.
function Hooks:ApplyReplace()
	if InCombatLockdown() then ns:Safely("applyReplace", function() Hooks:ApplyReplace() end); return end
	local function apply(frame, wanted)
		if not frame:IsShown() then return self:ParkClosed(frame) end
		if wanted then
			if frame:GetParent() ~= parked then frame:SetParent(parked) end
		elseif frame:GetParent() == parked then
			-- Returning a frame that Blizzard still counts as open would make
			-- the next B press close it invisibly; close it now instead.
			frame:SetParent(originalParent)
			frame:Hide()
		end
	end
	for i = 1, (NUM_CONTAINER_FRAMES or 13) do
		local frame = _G["ContainerFrame" .. i]
		if frame and frame.GetID then apply(frame, managed(frame:GetID())) end
	end
	if ContainerFrameCombinedBags and ContainerFrameCombinedBags.GetParent then apply(ContainerFrameCombinedBags, managed(ns.BACKPACK)) end
end


-- (2.6.1-beta1, Shweep: "players have no way to easily open up Blizzard's bags if they ever need to in a sticky
-- situation ... I just want to give the players a way to get to the bags easily without having to change the setting
-- about how they get opened. So this way they can open the game's bags from Bagsmith") A visit to Blizzard's bags, from
-- the bags window's own button (Frames/View.lua): BagSmith's bags close and stand aside, Blizzard's own open, and when
-- they close BagSmith stands in again. Nothing is saved: 'Open with the Bag Keybind' stays as it is, and a reload always
-- comes back to BagSmith.
-- (2.6.1-beta2) The other way, as agreed ("I want you to build it the way I asked, and then if it doesn't work, then we
-- can always revert the other way"). beta1 opened Blizzard's bags itself, in the same press (OpenAllBags), and the game
-- counted what they then did as BagSmith's doing: his report with a gamepad, "after swapping to Blizz bags using gamepad
-- and then closing them w/ B", ADDON_ACTION_FORBIDDEN on SetPreferredGamepadInteractTarget from the game's own closing
-- (its frame manager, then its gamepad action bars), the same call 2.5.0-beta16's Put on Action Bar was refused at. So
-- BagSmith only steps aside here, and the press that opens Blizzard's bags is the player's own bag key: the game opens
-- them by its own code, with nothing of BagSmith's in it. Nothing of the game's is called, and none of its frames is
-- shown or hidden while it can be seen:
--   * a frame the game counts open, unseen under BagSmith's hidden frame (the bag key opens the game's bags there each
--     time it opens BagSmith's), is closed there first, where none of its own show or hide code runs (2.5.0-beta8);
--   * closed frames go back to their own place, and at the visit's end back under the hidden frame, the same way;
--   * BagSmith never closes Blizzard's bags. If its own bags open while Blizzard's are on the screen, both stay, and
--     the visit lasts until the player closes Blizzard's.
Hooks.visiting = false
local function blizzardBagFrames()
	local out = {}
	if type(ContainerFrameCombinedBags) == "table" then out[#out + 1] = ContainerFrameCombinedBags end
	for i = 1, (NUM_CONTAINER_FRAMES or 13) do
		local f = _G["ContainerFrame" .. i]
		if type(f) == "table" then out[#out + 1] = f end
	end
	return out
end
-- One of Blizzard's bag frames is on the screen (shown, and not parked under BagSmith's hidden frame).
function Hooks:BlizzardBagsShown()
	for _, f in ipairs(blizzardBagFrames()) do
		local ok, shown = pcall(f.IsShown, f)
		if ok and shown and not (f.GetParent and f:GetParent() == parked) then return true end
	end
	return false
end
-- (2.7.2-beta6) One of Blizzard's MAIN bag windows is on the screen: the combined one, or the backpack's own. (The
-- reagent bag's window, and with separate bags each other bag's, are not: see the visit's end, below.)
function Hooks:BlizzardMainBagsShown()
	for _, f in ipairs(blizzardBagFrames()) do
		local ok, shown = pcall(f.IsShown, f)
		if ok and shown and not (f.GetParent and f:GetParent() == parked) then
			if f == _G.ContainerFrameCombinedBags then return true end
			local okID, id = pcall(f.GetID, f)
			if okID and id == ns.BACKPACK then return true end
		end
	end
	return false
end
-- Each of Blizzard's bag frames tells BagSmith when it closes (hooked once each; frames the game makes later are picked
-- up at the next visit). The visit ends a frame later, so the press that closed them doesn't open BagSmith as well. A
-- frame only tells when it was on the screen, so a visit can't end before Blizzard's bags have been open.
local watched = setmetatable({}, { __mode = "k" })
function Hooks:WatchVisit()
	for _, f in ipairs(blizzardBagFrames()) do
		if not watched[f] and f.HookScript then
			watched[f] = true
			f:HookScript("OnHide", function() if Hooks.visiting then C_Timer.After(0, function() Hooks:EndVisitIfClosed() end) end end)
			-- (2.6.1-beta3) and when it comes onto the screen while BagSmith stands ready (Hooks:Arm): BagSmith's own
			-- bags go a frame later, outside the game's opening
			f:HookScript("OnShow", function() if Hooks.armed then Hooks.readyOpened = true; C_Timer.After(0, function() Hooks:ArmedOpened() end) end end)
		end
	end
end
Hooks.VISIT_COMBAT = L["BagSmith can't step aside in combat. Try again once combat ends."]   -- (as Clean Up says it, ns.CLEAN_IN_COMBAT)
-- What the press says, in chat and across the screen (a gamepad's player may have no chat in sight): the next press is
-- theirs. With the bag key's name where the game tells it (Core/KeyBinds.lua).
Hooks.VISIT_BEGUN = L["BagSmith is standing aside. Press %s and Blizzard's bags will open. BagSmith is back when you close them."]
Hooks.VISIT_HINT = L["Press %s for Blizzard's bags"]
-- (2.6.1-beta3) With the Controller UI on, the keyboard's key is no help ("your bag key (B)" named the pad's Back to a
-- gamepad's player), and the gamepad has no bags button of its own (the game's source: its bags are on the radial): a
-- pad button the player has put on the bags is named if there is one, else the words name no key.
Hooks.VISIT_BEGUN_PAD = L["BagSmith is standing aside. Open your bags again and Blizzard's bags will open. BagSmith is back when you close them."]
Hooks.VISIT_HINT_PAD = L["Open your bags again for Blizzard's bags"]
function Hooks:BagKeyWords()
	local KB = ns.KeyBinds
	if ns.Controller and ns.Controller.On and ns.Controller:On() then
		local pad = KB and KB.BagPadKey and KB:BagPadKey() or nil
		return pad and L["your bags button (%s)"]:format(pad) or nil
	end
	local keys = KB and KB.BagKeys and KB:BagKeys() or { "B" }
	local main = #keys > 0 and KB and KB.MainBagKey and KB:MainBagKey(keys) or keys[1]
	return main and L["your bag key (%s)"]:format(main) or L["your bag key"]
end
-- The chat line and the line across the screen for this player.
function Hooks:VisitWords()
	local key = self:BagKeyWords()
	if key then return Hooks.VISIT_BEGUN:format(key), Hooks.VISIT_HINT:format(key) end
	return Hooks.VISIT_BEGUN_PAD, Hooks.VISIT_HINT_PAD
end
-- BagSmith stands aside for Blizzard's bags: the frames the game counts open, unseen, are closed where they are (none
-- of the game's own code runs for it), their closed frames go back to their own place, and each is watched.
local function standAside()
	for _, f in ipairs(blizzardBagFrames()) do
		if f:IsShown() and f:GetParent() == parked then f:Hide() end
	end
	Hooks:ApplyReplace()
	Hooks:WatchVisit()
end
-- (2.7.0-beta1, Shweep after beta3: "yes bring back one press for mouse and keyboard, the change for controller worked
-- perfectly on beta3 no issue at all"; and of 2.6.1-beta1's one press, "keyboard was fine w/ previous mode btw") One
-- press with the mouse too. 2.7.0 to 2.7.2 did it by calling the game's own OpenAllBags from here, on the reasoning that
-- what the game had refused after such a call was in its gamepad bars' code.
-- (2.7.3-beta1) That call is gone, and BagSmith's code calls none of the game's bag functions. A player's report and
-- taint log (19 Dec: the game refused to learn plans and to put a spike on a shield, "BagSmith tried to call the
-- protected function") and Shweep's own try ("I did get: false BagSmith"): opened from an addon, the game's bag setup is
-- written under the addon's mark; the next time the game opens its bags itself it reads that, and at the bank its bank
-- window's opening passes the mark to the bank panel's bank type, which every item right-click reads. From then until a
-- /reload the game refused the item uses it protects.
-- One press is kept, and the game opens its own bags (Shweep, of a plain game macro pressing the game's backpack
-- button: "B worked with that Macro"): while the pointer rests on the Blizzard's Bags button, a button of the game's
-- secure kind lies over it (Hooks:OfferClick), and the click is its: BagSmith stands aside first (its PreClick), the
-- click then presses the game's own bag bar buttons, one a line (Hooks:ClickMacro: the backpack's, each bag's own where
-- the game's bags are not combined, the reagent bag's), and BagSmith's bags close after (its PostClick). The game's bag
-- buttons do something else with a modifier held or an item on the pointer, so then nothing is pressed for them, and
-- the words for the bag key are said: the two steps, as when that button can't be offered (in combat, or on a client
-- without those buttons). If none of Blizzard's bags is on the screen a frame after the click, the same words.
-- The secure button belongs to the screen, never to BagSmith's window: one of the game's protected kind inside the
-- bags window would keep the window from opening and closing in combat. So it is placed by the screen's own measure,
-- only while the pointer is on the visible button, and put away when the pointer leaves, the window closes or combat
-- starts.
-- With the Controller UI on nothing changes: a mouse click stays two steps, and the gamepad's A is 2.6.1-beta3's press.
local function padOn() return (ns.Controller and ns.Controller.On and ns.Controller:On()) and true or false end
function Hooks:SayVisit()
	local chat, hint = self:VisitWords()
	ns:Print("%s", chat)
	if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(hint, 0.98, 0.78, 0.46) end
end
-- The two steps: BagSmith stands aside and says which press opens Blizzard's bags. What the visible button's own click
-- does (in combat it says why not), and what the secure button's click falls back to.
function Hooks:VisitBlizzardBags()
	if InCombatLockdown() then ns:Print(Hooks.VISIT_COMBAT); return false end
	if not self.armed then
		self.visiting = true
		standAside()
	end
	self.armed = false   -- (standing ready already, with a gamepad on the button: the same, from here on with BagSmith's bags shut)
	if ns.Window and ns.Window.IsShown and ns.Window:IsShown() then ns.Window:Hide() end
	-- (2.7.3-beta1) the words only while there is a press to make: with Blizzard's bags on the screen already (BagSmith's
	-- own bags opened beside them during a visit, and the button clicked again), BagSmith's bags just close
	if not self:BlizzardBagsShown() then self:SayVisit() end
	ns:Debug("Blizzard's bags: a visit began, BagSmith stands aside")
	return true
end
-- A frame after the click that opened them: none on the screen (the game had one counted open, has none to show, or
-- would not be pressed): the next press is the player's, and the words say so
function Hooks:SayIfNotOpen()
	if self.visiting and not self:BlizzardBagsShown() then self:SayVisit() end
end
-- (2.7.3-beta1) Whether the game shows its held bags as one window: asked of the game, which only answers.
local function gameBagsCombined()
	local m = _G.ContainerFrameSettingsManager
	if type(m) == "table" and type(m.IsUsingCombinedBags) == "function" then
		local ok, on = pcall(m.IsUsingCombinedBags, m)
		if ok then return on and true or false end
	end
	if type(GetCVarBool) == "function" then
		local ok, on = pcall(GetCVarBool, "combinedBags")
		if ok then return on and true or false end
	end
	return false
end
Hooks.GameBagsCombined = gameBagsCombined   -- (for the tests)
-- The game's own bag bar buttons, as its source names them: the backpack's, the four bags', the reagent bag's. A plain
-- click on one opens or closes its bag (with the game's bags combined, the backpack's does it for the one window).
Hooks.CLICK_BACKPACK = "MainMenuBarBackpackButton"
Hooks.CLICK_BAGS = { "CharacterBag0Slot", "CharacterBag1Slot", "CharacterBag2Slot", "CharacterBag3Slot" }
Hooks.CLICK_REAGENT = "CharacterReagentBag0Slot"
-- In combat BagSmith is not aside, so a line presses nothing then. (A modifier held, which makes the game's buttons do
-- something else, is seen before the click is acted on, Hooks:ClickBegins: no second condition here, to keep six lines
-- inside a macro's 255 characters.)
Hooks.CLICK_WHEN = "[nocombat]"
Hooks.CLICK_MAX = 255
-- What the click presses: every one of Blizzard's bags, each by its own button, a line each. Nil where the game has no
-- backpack button to press (then the click is the two steps).
function Hooks:ClickMacro()
	if type(_G[Hooks.CLICK_BACKPACK]) ~= "table" then return nil end
	local names = { Hooks.CLICK_BACKPACK }
	if not gameBagsCombined() then for _, n in ipairs(Hooks.CLICK_BAGS) do names[#names + 1] = n end end
	names[#names + 1] = Hooks.CLICK_REAGENT
	local lines = {}
	for _, n in ipairs(names) do
		if type(_G[n]) == "table" then lines[#lines + 1] = ("/click %s %s"):format(Hooks.CLICK_WHEN, n) end
	end
	local text = table.concat(lines, "\n")
	if #text > Hooks.CLICK_MAX then return nil end   -- (longer than a macro may be: the two steps)
	return text
end
-- The secure button, made once, out of combat: the screen's own child, clicked on the mouse button's release.
Hooks.CLICK_NAME = "BagSmithBlizzardBagsClick"
function Hooks:Clicker()
	if self.clicker ~= nil then return self.clicker or nil end
	if InCombatLockdown() or type(CreateFrame) ~= "function" or not UIParent then return nil end
	self.clicker = false
	local ok, b = pcall(CreateFrame, "Button", Hooks.CLICK_NAME, UIParent, "SecureActionButtonTemplate")
	if not ok or type(b) ~= "table" or type(b.SetAttribute) ~= "function" then return nil end
	b:Hide()
	b:SetAttribute("type", "macro")
	b:SetAttribute("macrotext", "")
	b:SetAttribute("useOnKeyDown", false)
	if b.RegisterForClicks then b:RegisterForClicks("LeftButtonUp") end
	b:SetScript("PreClick", function(btn) Hooks:ClickBegins(btn) end)
	b:SetScript("PostClick", function(btn) Hooks:ClickEnded(btn) end)
	-- the visible button's own tooltip and look, as if the pointer were on it
	b:SetScript("OnEnter", function(btn)
		local v = btn.over
		local on = v and v.GetScript and v:GetScript("OnEnter")
		if on then on(v) end
	end)
	b:SetScript("OnLeave", function() Hooks:WithdrawClick() end)
	self.clicker = b
	return b
end
-- The pointer came onto the Blizzard's Bags button (Frames/View.lua): the secure button over it, where a click can be
-- one press. True when it lies there.
function Hooks:OfferClick(btn)
	if padOn() or self.visiting or self.inCombat or InCombatLockdown() then return false end
	if not (btn and btn.GetRect and btn.IsVisible and btn:IsVisible()) then return false end
	local macro = self:ClickMacro()
	if not macro then return false end
	local b = self:Clicker()
	if not b then return false end
	if b:IsShown() and b.over == btn then return true end
	local left, bottom, w, h = btn:GetRect()
	if not (left and bottom and w and h) then return false end
	local own, screen = btn.GetEffectiveScale and btn:GetEffectiveScale() or 1, UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	local k = (own and screen and screen > 0) and own / screen or 1
	b.over = btn
	if btn.GetFrameStrata then b:SetFrameStrata(btn:GetFrameStrata()) end
	b:SetFrameLevel((btn.GetFrameLevel and btn:GetFrameLevel() or 1) + 10)
	b:ClearAllPoints()
	b:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", left * k, bottom * k)
	b:SetSize(w * k, h * k)
	b:SetAttribute("macrotext", macro)
	b:Show()
	return true
end
-- Away again: the pointer left it, BagSmith's window closed, a click was made, or combat is starting.
function Hooks:WithdrawClick()
	local b = self.clicker
	if not b then return end
	local v = b.over
	b.over = nil
	if b:IsShown() and not InCombatLockdown() then b:Hide() end
	local off = v and v.GetScript and v:GetScript("OnLeave")
	if off then off(v) end
end
-- The secure button's click, before the game acts on it: whether the game's bag buttons may be pressed for it, and
-- BagSmith aside if so.
function Hooks:ClickBegins(b)
	self.clickOpening = nil
	if InCombatLockdown() then return end   -- (nothing can be set now, and its lines press nothing in combat)
	local held = (type(CursorHasItem) == "function" and CursorHasItem()) or (type(GetCursorInfo) == "function" and GetCursorInfo() ~= nil)
	local plain = not (type(IsModifiedClick) == "function" and IsModifiedClick())
	local macro = (not held and plain and not padOn() and not self.inCombat) and self:ClickMacro() or nil
	b:SetAttribute("macrotext", macro or "")
	if not macro then return end
	if not self.armed then
		self.visiting = true
		standAside()
	end
	self.armed = false
	self.clickOpening = true
end
-- And after the game has acted: BagSmith's own bags close, as on every visit. Not pressed for (in combat, a modifier
-- held, an item on the pointer): the two steps.
function Hooks:ClickEnded(b)
	local opening = self.clickOpening
	self.clickOpening = nil
	self:WithdrawClick()
	if not opening then return self:VisitBlizzardBags() end
	if ns.Window and ns.Window.IsShown and ns.Window:IsShown() then ns.Window:Hide() end
	ns:Debug("Blizzard's bags: a visit began, opened by the game's own bag buttons (%s)", self:BlizzardBagsShown() and "they are open" or "not open yet")
	C_Timer.After(0, function() Hooks:SayIfNotOpen() end)
	return true
end
-- (2.6.1-beta3, Shweep on beta2 with a controller: "are you sure there is no better way to do this, this kinda sucks
-- tbh") One press with a gamepad. While the gamepad's choice rests on the Blizzard's Bags button, BagSmith stands
-- ready: aside already (the hooks let the game's bag calls pass, the game's frames wait in their own place), its own
-- bags still open, and A is the game's own bag command (Core/Controller.lua, C:BindUse: an override binding, as the
-- item menu's entries the game must do itself have had since 2.5.0). So A opens Blizzard's bags by the game's own code,
-- from the player's own press, with nothing of BagSmith's in it; and BagSmith's bags close a frame after Blizzard's
-- come onto the screen (ArmedOpened). The choice moving on, BagSmith's bags closing, or combat starting lets go
-- (Disarm): BagSmith stands in again as if nothing had been asked. Whatever opens the game's bags while BagSmith stands
-- ready (the player's bags button too) starts the visit.
Hooks.armed = false
function Hooks:Arm()
	if self.armed then return true end
	if self.visiting or self.inCombat or InCombatLockdown() then return false end
	if not (ns.Window and ns.Window.IsShown and ns.Window:IsShown()) then return false end   -- (ready from BagSmith's open bags only)
	self.visiting, self.armed, self.readyOpened = true, true, nil
	standAside()
	ns:Debug("Blizzard's bags: standing ready (the gamepad is on the button)")
	return true
end
-- A frame after one of Blizzard's bags came onto the screen while BagSmith stood ready: it is a visit, and BagSmith's
-- own bags close. (The gamepad has let go by then, the game's window having taken it: readyOpened remembers.)
function Hooks:ArmedOpened()
	if not (self.visiting and self.readyOpened) then return end
	self.readyOpened = nil
	if not self:BlizzardBagsShown() then return end
	self.armed = false
	if ns.Window and ns.Window.IsShown and ns.Window:IsShown() then ns.Window:Hide() end
	ns:Debug("Blizzard's bags: opened by the game while BagSmith stood ready; a visit began")
end
-- (2.7.0-beta6, Shweep: "w/ controller UI, can we also close BagSmith when a player clicks the use Blizz Bags button like
-- keyboard/mouse do?") In the game BagSmith's bags stayed open beside Blizzard's after that press. As one of the game's
-- bag windows comes onto the screen the game gives it the gamepad, and BagSmith's window, losing it, lets go here.
-- That can happen before BagSmith's own watch on the game's window has had its turn (the game's own handling of its
-- window comes first), and then nothing remembered that BagSmith had stood ready, so ArmedOpened never ran. Now
-- letting go with Blizzard's bags already on the screen is the visit beginning: BagSmith's own bags close a frame
-- later, outside the game's opening, whichever of the two had its turn first.
function Hooks:Disarm()
	if not self.armed then return end
	self.armed = false
	if self.visiting and self:BlizzardBagsShown() then
		if not self.readyOpened then
			self.readyOpened = true
			C_Timer.After(0, function() Hooks:ArmedOpened() end)
		end
		return
	end
	self:EndVisit()   -- (over: Blizzard's bags are not on the screen)
end
-- The visit is over once none of Blizzard's bags is showing: BagSmith stands in again. In combat their frames can't be
-- parked, so it waits for combat's end (and stays a visit until then: the bag key keeps opening Blizzard's bags).
-- (2.7.2-beta5 and beta6, Shweep: "if you click 'blizzard's bags' button and then close those bags w/ bag keybind 'b'
-- then you are stuck with blizzards bags opening w/ subsequent 'b' keybind presses until you close them w/ esc or the
-- click close"; his /bs debug from the game: the bag key on TOGGLEBACKPACK, the game's bags combined, and after that
-- key "visiting true bags shown true", "6 bag 5 visible true") The click opens every one of the game's bags, which with
-- its bags combined is two windows, the combined one and the reagent bag's own; Toggle Backpack, Forever's stock action
-- for B, closes only the combined one; a bag of Blizzard's was still on the screen, so the visit went on. beta5 made
-- the click open only what that key closes; his answer: "what if the player actually really does expect that to open
-- up all of their blizzard bags? ... I don't think it really solves the exact problem". So the click opens them all,
-- as since 2.7.0, and THE VISIT ENDS WHEN THE MAIN BAGS CLOSE: the combined window, or the backpack's own, whatever
-- closed it. Another of Blizzard's bag windows still on the screen then is put out of sight as BagSmith stands in
-- again (ApplyReplace: under the hidden frame, where the game still counts it open, as every bag of the game's is
-- while BagSmith stands in).
-- With the Controller UI on the rule is as it was, every bag closed (his word: "we can handle it one way for
-- controller and a different way for keyboard"): there the click opens nothing itself, the game's own bag command
-- opens the combined window alone, and hiding one of the game's bag windows from BagSmith's code is what the game
-- refused there in 2.6.1-beta1.
local function visitDone()
	if padOn() then return not Hooks:BlizzardBagsShown() end
	return not Hooks:BlizzardMainBagsShown()
end
Hooks.VisitDone = visitDone   -- (for the tests)
local function over(why)
	Hooks.visiting, Hooks.armed, Hooks.readyOpened = false, false, nil
	Hooks:ApplyReplace()
	ns:Debug("Blizzard's bags: the visit is over (%s)", why)
	ns:Fire("BLIZZARD_VISIT_ENDED")   -- (the gamepad's keys follow: Core/Controller.lua)
end
function Hooks:EndVisitIfClosed()
	if not self.visiting or not visitDone() then return end
	if InCombatLockdown() then ns:Safely("blizzardVisit", function() Hooks:EndVisitIfClosed() end); return end
	over("Blizzard's bags closed")
end
-- BagSmith's bags opened during a visit (/bs, the minimap button, a key of its own, the bank). Blizzard's not on the
-- screen (not opened yet, or closed in combat): the visit is over. On the screen: they stay, BagSmith never closes
-- them, and the visit lasts until the player does.
function Hooks:EndVisit()
	if not self.visiting or not visitDone() then return end
	if InCombatLockdown() then ns:Safely("blizzardVisitEnd", function() Hooks:EndVisit() end); return end
	over("BagSmith stands in again")
end
-- Combat starting while BagSmith stands ready: let go at once, while the game's frames can still be moved, and not
-- again until it is over.
ns:OnSignal("COMBAT_STARTED", function()
	Hooks.inCombat = true
	if Hooks.armed then Hooks:Disarm() end
	-- (2.7.3-beta1) the secure button goes while it still may (a fight locks the game's protected buttons where they are)
	local b = Hooks.clicker
	if b then b.over = nil; if b:IsShown() then pcall(b.Hide, b) end end
end)
ns:OnSignal("MAIN_HIDDEN", function() if Hooks.clicker and Hooks.clicker.over then Hooks:WithdrawClick() end end)
ns:OnSignal("COMBAT_ENDED", function() Hooks.inCombat = nil end)

-- Addon compartment (the minimap dropdown that lists addons). Declared in
-- the TOC; the client calls this global by name.
function BagSmith_OnAddonCompartmentClick()
	ns.Window:Toggle()
end

ns:OnSignal("ADDON_READY", function()
	Hooks:Install()
	Hooks:ApplyReplace()   -- (2.5.0-beta8) the closed frames parked from the start
end)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key == nil or key == "replaceBlizzardBags" then Hooks:ApplyReplace() end
end)
