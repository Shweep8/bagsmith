--[[
	Core/Pawn.lua

	Pawn support. With the Pawn addon installed and its "Show bag upgrade
	advisor" option on, BagSmith shows Pawn's green upgrade arrow on the
	icons it draws for your own items (the bags window, Recent, bag windows,
	the bank window, the Loot Helper). Not on another character's saved bags:
	Pawn compares against the current character's gear.

	Pawn is asked per item, through pcall, the way Pawn's own notes for bag
	addons describe (see the comment above P:Present). Its upgrade check
	budgets its own time, so it can answer nil ("not yet"): the last known
	answer is kept and BagSmith asks again shortly.

	(1.12.0-beta1) A Pawn column for List view (Settings > Bag Columns, Bank
	Columns), off until ticked: how much of an upgrade Pawn says an item is.
	It reads the answers the arrows already have and asks nothing itself
	(see P:Amount and the column at the end of this file).

	(2.2.0-beta1, Shweep: "Similar to PAWN, can we support an upgrade arrow
	from these three"; "let's hold on gear quest for now and handle the other
	two in 2.2"; "one at a time - per the marks and how you set them"; "yes
	like pawn"; "let's expand this to be same as AH prices where we ask which
	is your main one ... follow the same logical pattern") Upgrade sources, as
	Core/AH.lua has price sources: Pawn, Sharpie's Gear Judge and Forever
	Leveling BiS, each read only through its own public interface, and any
	addon that registers one through BagSmith.API 1.4. One is in use at a time
	(Settings > Addon Sources > Gear Upgrades > Upgrade Source,
	ns.db.upgradeSource): the arrow (the Icon Corners mark, where the player
	put it), the Upgrade column and its sort all come from it. The Loot and
	Disenchant Helpers hold back what ANY upgrade addon that is on calls an
	upgrade (P:HeldUpgrade). Everything below that was Pawn's is now the
	source in use's; the names (ns.Pawn, the "pawn" corner mark and column
	keys, makeRoomHoldPawn and deHoldPawn) stay, so nobody's saved setup
	changes. Nothing of any of these addons is copied: BagSmith calls only
	what each documents for other addons.
--]]
local ADDON, ns = ...
local L = ns.L
local P = {}
ns.Pawn = P

local ARROW_ATLAS = "bags-greenarrow"                          -- Blizzard's own upgrade arrow (what Pawn uses in the default bags)
local ARROW_FILE = "Interface\\AddOns\\Pawn\\Textures\\UpgradeArrow"   -- Pawn's, if the atlas is missing
-- (2.2.0-beta1) BagSmith's own up chevron in the game's green, when neither the atlas nor Pawn is there (an upgrade
-- addon other than Pawn on a client without the atlas): no other addon's art is used.
local OWN_FILE = "Interface\\AddOns\\BagSmith\\Media\\ui-chev-up.tga"
local GREEN = { 0.1, 1, 0.1 }
local function artKind()
	if C_Texture and C_Texture.GetAtlasInfo and C_Texture.GetAtlasInfo(ARROW_ATLAS) then return "atlas" end
	local pawn = P.SOURCES and P.SOURCES.pawn   -- (the table is made below)
	if pawn and pawn.installed() then return "pawn" end
	return "own"
end
local SIZE = 0.45                                              -- of the icon, like the junk coin

-- Pawn's own guidance for bag addons (PawnBags.lua): ask
-- PawnShouldItemLinkHaveUpgradeArrow(link, true) for each item; nil means
-- Pawn can't answer yet (it budgets its own time, so a burst of questions,
-- such as redrawing every row on a resize, gets nil for some), so check
-- back soon on a timer; and register with PawnRegisterThirdPartyBag to be
-- told when every arrow should be refreshed (settings or scales changed).
------------------------------------------------------------------------
-- (2.2.0-beta1) The upgrade sources, in the shape of Core/AH.lua's price sources. Each says:
--   name          as players see it (Settings, the helpers' words)
--   installed()   whether it is there and offers what BagSmith asks
--   on()          its own switch for upgrade arrows in bags (Pawn's bag upgrade advisor, Sharpie's Show Bag Arrows,
--                 Leveling BiS's Bag upgrades): off, it marks nothing and holds nothing back, as with Pawn before
--   ready()       optional: whether it has finished starting up (Pawn's PawnIsInitialized)
--   ask(link, fresh) -> true / false, or nil and true for "not yet"; a third result, when it has one, is its number
--                 for an upgrade (see amountText). fresh: the helpers' check right before acting (never rationed).
--   amount(link)  optional: its number for an upgrade, asked separately (Pawn)
--   amountText(n) the Upgrade column's text for its number
--   offText       what Settings says while its switch is off; columnOff, the Upgrade column's greyed reason
------------------------------------------------------------------------
local SOURCES = {}
P.SOURCES = SOURCES
P.ORDER = { "pawn", "sharpies", "flb" }

SOURCES.pawn = {
	name = "Pawn",
	installed = function() return type(_G.PawnShouldItemLinkHaveUpgradeArrow) == "function" end,
	-- Pawn's own switch for its bag arrows.
	on = function()
		local c = _G.PawnCommon
		if type(c) == "table" and c.ShowBagUpgradeAdvisor == false then return false end
		return true
	end,
	ready = function() return _G.PawnIsInitialized ~= false end,
	ask = function(link)
		local ok, res = pcall(_G.PawnShouldItemLinkHaveUpgradeArrow, link, true)   -- true: check the player's level
		if not ok or res == nil then return nil, true end
		return res and true or false
	end,
	-- (1.12.0-beta1) Two of Pawn's own functions, both described in Pawn.lua for callers: PawnGetItemData(link) gives
	-- its record of the item, and PawnIsItemAnUpgrade(item, true) a list with one entry per scale the item is an
	-- upgrade for, each with a PercentUpgrade (0.15 is 15%); "true" asks it not to rescan the player's gear for this.
	-- The largest is kept. Pawn uses a huge number (PawnBigUpgradeThreshold, 100) when there is nothing in the slot to
	-- compare with, and gives no list at all for an item that is only a higher item level: both come back as "an
	-- upgrade, no number". A Pawn without these two functions gives no numbers and the column shows the arrow alone.
	amount = function(link)
		local out
		if type(_G.PawnGetItemData) == "function" and type(_G.PawnIsItemAnUpgrade) == "function" then
			local ok, item = pcall(_G.PawnGetItemData, link)
			if ok and type(item) == "table" then
				local ok2, info = pcall(_G.PawnIsItemAnUpgrade, item, true)
				if ok2 and type(info) == "table" then
					local big = tonumber(_G.PawnBigUpgradeThreshold) or 100
					for _, u in ipairs(info) do
						local pct = type(u) == "table" and tonumber(u.PercentUpgrade) or nil
						if pct and pct == pct and pct > 0 and pct < big and (not out or pct > out) then out = pct end
					end
				end
			end
		end
		return out
	end,
	amountText = function(n) return ("+%d%%"):format(math.max(1, math.floor(n * 100 + 0.5))) end,
	offText = L["Pawn's bag upgrade advisor is off, so it marks no upgrades for now. You can turn it on in Pawn's options."],
	columnOff = L["Pawn's bag upgrade advisor is off, so there is nothing to show. You can turn it on in Pawn's options."],
}

-- Sharpie's Gear Judge, through SharpiesGearJudgeAPI (its SGJ_API.lua and SGJ_API_Info.md, API version 1, made for
-- other addons): ScoreItem(link) is a full evaluation of the item against the player's gear, the same numbers its
-- tooltip shows. Its own arrows call an item an upgrade when it beats what it would replace by more than 0.01 of its
-- score (its VERDICT_EPS): upgrade > 0.01 here. Its switch is Show Bag Arrows (SGJ_Settings.ShowBagArrows, on unless
-- false). Each answer being a full evaluation, at most SGJ_PER_PASS new items are asked in one pass or one frame;
-- the rest wait for the next pass, a quarter second later, as Pawn rations itself.
local function sgjApi()
	local a = _G.SharpiesGearJudgeAPI
	if type(a) == "table" and type(a.ScoreItem) == "function" then return a end
	return nil
end
P.SGJ_PER_PASS = 12
P.sgjAsked = 0
SOURCES.sharpies = {
	name = "Sharpie's Gear Judge",
	installed = function() return sgjApi() ~= nil end,
	on = function() return not (type(_G.SGJ_Settings) == "table" and _G.SGJ_Settings.ShowBagArrows == false) end,
	ask = function(link, fresh)
		local a = sgjApi()
		if not a then return nil, true end
		-- not gear: nothing to evaluate, and nothing counted
		-- (2.6.0-beta3) C_Item's first: Forever has no plain GetItemInfoInstant, so this check was skipped there
		local instant = (C_Item and C_Item.GetItemInfoInstant) or rawget(_G, "GetItemInfoInstant")
		if type(instant) == "function" then
			local _, _, _, equipLoc = instant(link)
			if equipLoc == "" or equipLoc == "INVTYPE_NON_EQUIP" or equipLoc == "INVTYPE_BAG" then return false end
		end
		if not fresh then
			local now = GetTime and GetTime() or 0
			if now ~= P.sgjFrame then P.sgjFrame, P.sgjAsked = now, 0 end   -- a new frame, a new allowance (as a pass)
			if P.sgjAsked >= P.SGJ_PER_PASS then return nil, true end
			P.sgjAsked = P.sgjAsked + 1
		end
		local ok, r, why = pcall(a.ScoreItem, link)
		if not ok then return nil, true end
		if type(r) == "table" then
			if r.equipped then return false end
			local up = tonumber(r.upgrade)
			if up and up == up and up > 0.01 and up < math.huge then
				local pct = tonumber(r.upgradePct)
				return true, false, (pct and pct == pct and pct > 0 and pct < math.huge) and pct or nil
			end
			return false
		end
		-- not loaded yet, Sharpie's still starting, or an error inside it: "not yet", never "no"
		if why == "NOT_EQUIPPABLE" or why == "NOT_USABLE" or why == "BAD_LINK" then return false end
		return nil, true
	end,
	amountText = function(n) return ("+%.1f%%"):format(n) end,
	offText = L["Sharpie's Gear Judge's bag arrows are off, so it marks no upgrades for now. You can turn them on in its options."],
	columnOff = L["Sharpie's Gear Judge's bag arrows are off, so there is nothing to show. You can turn them on in its options."],
}

-- Forever Leveling BiS, through ForeverLevelingBiS_API (its API.md: "You may call this API from any addon"). Its green
-- bag arrow is GetGain(link, nil, { carried = true }) at or above UPGRADE_GAIN (version 4 on; the gain is in its own
-- score points, the green number its tooltip prints), and the second result says the item or the worn gear is still
-- loading. Before version 4 there is only IsUpgrade(link). Its switch is Bag upgrades (GetBagSettings().arrows,
-- version 5 on; IsUpgrade itself answers false while it is off).
local function flbApi()
	local a = _G.ForeverLevelingBiS_API
	if type(a) == "table" and type(a.IsUpgrade) == "function" then return a end
	return nil
end
SOURCES.flb = {
	name = "Forever Leveling BiS",
	installed = function() return flbApi() ~= nil end,
	on = function()
		local a = flbApi()
		if a and type(a.GetBagSettings) == "function" then
			local ok, set = pcall(a.GetBagSettings)
			if ok and type(set) == "table" and set.arrows == false then return false end
		end
		return true
	end,
	ask = function(link)
		local a = flbApi()
		if not a then return nil, true end
		if type(a.GetGain) == "function" and (tonumber(a.version) or 1) >= 4 then
			local ok, gain, wait = pcall(a.GetGain, link, nil, { carried = true })
			if not ok or wait then return nil, true end
			local least = tonumber(a.UPGRADE_GAIN) or 0.05
			if type(gain) == "number" and gain == gain and gain >= least and gain < math.huge then return true, false, gain end
			return false
		end
		local ok, up = pcall(a.IsUpgrade, link)
		if not ok then return nil, true end
		return up and true or false
	end,
	amountText = function(n) return ("+%.1f"):format(n) end,
	offText = L["Forever Leveling BiS's Bag upgrades switch is off, so it marks no upgrades for now. You can turn it on in its settings."],
	columnOff = L["Forever Leveling BiS's Bag upgrades switch is off, so there is nothing to show. You can turn it on in its settings."],
}

-- Whether a source is there (and, for one another addon added, not switched off or still joining), and whether it is on.
function P:Installed(k)
	local src = k and SOURCES[k]
	if not src or src.off or src.joining then return false end
	local ok, v = pcall(src.installed)
	return ok and v and true or false
end
function P:SourceOn(k)
	local src = k and SOURCES[k]
	if not src then return false end
	local ok, v = pcall(src.on)
	if not ok or not v then return false end
	if src.ready then
		local ok2, r = pcall(src.ready)
		if not ok2 or not r then return false end
	end
	return true
end
-- A source that is there and on: its arrows show, and it holds things back in the helpers.
function P:SourceActive(k) return self:Installed(k) and self:SourceOn(k) end
-- The source in use, or nil when no upgrade addon is installed. A picked one that is installed is used, on or off
-- (off, it marks nothing, and Settings says so). Automatic uses the first installed one whose arrows are on, in ORDER
-- (Pawn first, so nobody's arrows change on update), or the first installed one when none is on.
function P:Source()
	local want = ns.db and ns.db.upgradeSource or "auto"
	if want ~= "auto" and SOURCES[want] and self:Installed(want) then return want end
	local first
	for _, k in ipairs(self.ORDER) do
		if self:Installed(k) then
			if self:SourceOn(k) then return k end
			first = first or k
		end
	end
	return first
end
function P:SourceName() local k = self:Source(); return k and SOURCES[k].name or nil end
-- An upgrade addon is installed (before 2.2: Pawn is).
function P:Present() return self:Source() ~= nil end
-- The source in use's own switch for its bag arrows (true when there is none to be off).
function P:AdvisorOn()
	local k = self:Source()
	if not k then return true end
	local ok, v = pcall(SOURCES[k].on)
	if not ok then return true end
	return v and true or false
end
function P:Active() local k = self:Source(); return k ~= nil and self:SourceActive(k) end
-- The one upgrade addon that is on, by name, or nil when none or several are: the helpers' words for what they hold back.
function P:HoldName()
	local name
	for _, k in ipairs(self.ORDER) do
		if self:SourceActive(k) then
			if name then return nil end
			name = SOURCES[k].name
		end
	end
	return name
end

-- Pawn's last yes/no per item link: a nil answer keeps it, so arrows don't
-- vanish while Pawn is busy. Cleared when gear or Pawn's settings change.
P.memory = {}
-- Re-check passes ask Pawn only about items still waiting for an answer.
-- Pawn budgets its own work (about 8 ms every quarter second), so asking
-- about everything each time spent the budget on items already answered
-- and starved the last ones (gear set sections at the bottom). Passes start
-- where the last one left off and never give up; they slow down instead.
local BACKOFF = { 0.25, 0.5, 1, 2, 4, 5 }   -- s between passes while items wait
P.amount = {}   -- (1.12.0-beta1) per link, for an upgrade: Pawn's number for it, or false when it gave none (P:Amount)
-- (2.2.0-beta1) P.others: what the other upgrade addons that are on said, per source and link, for the helpers'
-- hold-back (P:HeldUpgrade); P.memoryFor: the source P.memory and P.amount are answers from.
P.others = {}
function P:Forget()
	P.memory = {}
	P.amount = {}
	P.others = {}
	P.memoryFor = nil
	P.level, P.lastUnknown = 1, nil
end

-- One pass over the items on screen. Items Pawn already answered keep that
-- answer (nothing is asked); the rest are asked, starting after the last
-- item asked in the previous pass, so no item is always last in line.
P.waiting = {}   -- links still waiting for an answer
function P:Pass()
	P.unknown, P.inPass, P.passWaiting = 0, true, {}
	P.sgjAsked = 0   -- (2.2.0-beta1) a new pass, a new allowance for Sharpie's Gear Judge
	local debug = ns.db and ns.db.debug
	local said = debug and {} or nil
	local list = {}
	ns.Buttons:EachLive(function(b) if b:IsShown() and b.filled and b.rec then list[#list + 1] = b end end)
	local n = #list
	local start = n > 0 and ((P.cursor or 0) % n) or 0
	for i = 1, n do
		local idx = ((start + i - 1) % n) + 1
		local b = list[idx]
		local waiting = b.rec.link and P.memory[b.rec.link] == nil
		P:Decorate(b, b.rec)
		if waiting then
			P.cursor = idx
			if said and #said < 8 then
				local a = P.memory[b.rec.link]
				said[#said + 1] = ("%s: %s"):format(b.rec.name or "?", a == true and "yes" or a == false and "no" or "not yet")
			end
		end
	end
	P.waiting = P.passWaiting
	if said and #said > 0 then ns:Debug("Pawn: asked %s", table.concat(said, ", ")) end
	-- (1.12.0-beta1) the Pawn column: rows on screen show answers that came in this pass, and a window sorted by the
	-- column sorts again. Only when something was answered, so a pass that learned nothing redraws nothing.
	if (P.answered or 0) ~= (P.answeredSeen or 0) then
		P.answeredSeen = P.answered
		if ns.Columns then ns.Columns:Changed("pawn") end
	end
	local mr = ns.MakeRoom
	if mr and mr.frame and mr.frame:IsShown() then mr:Paint() end
	-- (1.10.0-beta8) the Disenchant Helper's list, while it holds Pawn upgrades back, follows a changed answer
	local de = ns.Disenchant
	if de and de.PawnPass then de:PawnPass() end
	P.inPass = false
end
-- After a gear change Pawn may still answer from your old gear for a moment
-- (a firm "no" that wouldn't be asked again until the next redraw), so the
-- items on screen are asked again shortly after, whatever they said first.
P.GEAR_RECHECK = { 0.5, 1.5 }
function P:AfterGearChange()
	P:Forget()
	P:ScheduleRecheck(true)
	-- (each follow-up forgets again, so it asks fresh rather than keeping a
	-- "no" Pawn gave from the old gear)
	-- Like every other re-check, a follow-up that couldn't get every answer
	-- (Pawn rations its time) keeps checking.
	for _, delay in ipairs(P.GEAR_RECHECK) do
		C_Timer.NewTimer(delay, function()
			if not P:Present() then return end
			P:Forget(); P:Pass()
			if (P.unknown or 0) > 0 then P:ScheduleRecheck(true) end
		end)
	end
end
-- urgent: Pawn's refresh signal, a gear change or a newly shown item still
-- waiting: re-check within a quarter second, replacing a slower one pending.
function P:ScheduleRecheck(urgent)
	if urgent then
		P.level, P.lastUnknown = 1, nil
		P.recheckToken = (P.recheckToken or 0) + 1
		P.recheckPending = false
	end
	if P.recheckPending then return end
	P.recheckPending = true
	local token = P.recheckToken or 0
	local delay = BACKOFF[P.level or 1] or BACKOFF[#BACKOFF]
	C_Timer.After(delay, function()
		if token ~= (P.recheckToken or 0) then return end   -- replaced by a sooner one
		P.recheckPending = false
		P:Pass()
		local unknown = P.unknown or 0
		ns:Debug("Pawn: %d items not answered yet", unknown)
		if unknown == 0 then P.level, P.lastUnknown = 1, nil; return end
		-- Progress: keep the pace; none: slow down (never stop).
		if P.lastUnknown and unknown >= P.lastUnknown then P.level = math.min((P.level or 1) + 1, #BACKOFF) end
		P.lastUnknown = unknown
		P:ScheduleRecheck()
	end)
end

-- (2.2.0-beta1) One source's answer: true / false, or nil and true ("not yet"), and its number when it gave one. A
-- source's function runs protected; an error is "not yet", never "no".
local function askFrom(k, link, fresh)
	local src = SOURCES[k]
	if not (src and link) then return nil, false end
	local ok, a, pending, n = pcall(src.ask, link, fresh)
	if not ok or pending or a == nil then
		if not ok and src.addon then P:Failed(src) end
		return nil, true
	end
	return a and true or false, false, a and n or nil
end
-- (2.2.0-beta1) Answers are kept per source: a different source in use than the one the kept answers are from (the
-- player picked another, or Automatic moved on, before anything said so) forgets them before they are read or asked, so
-- two addons' answers never mix; the windows are told on the next frame (P:CheckSource), never inside the redraw that
-- read them.
function P:SyncMemory()
	local k = self:Source()
	if P.memoryFor == k then return end
	if P.memoryFor ~= nil then
		P.memory, P.amount = {}, {}
		if C_Timer and C_Timer.After then C_Timer.After(0, function() P:CheckSource() end) end
	end
	P.memoryFor = k
end
-- The source in use's answer (nil, false when none is active).
local function ask(link, fresh)
	local k = link and P:Source()
	if not k or not P:SourceActive(k) then return nil, false end
	P:SyncMemory()
	local a, pending, n = askFrom(k, link, fresh)
	if a == true and n ~= nil and not fresh then P.amount[link] = n end
	return a, pending
end
-- Is this item an upgrade, per Pawn? true / false, or nil when Pawn can't say
-- yet and there's no earlier answer. (A remembered false stays false.)
function P:IsUpgrade(rec)
	if not rec or rec.empty or rec.cached or not rec.link or not self:Active() then return nil end
	return self:IsUpgradeLink(rec.link)
end
-- fresh: ask Pawn now, never a remembered answer (the Loot Helper, right
-- before destroying something).
function P:IsUpgradeLink(link, fresh)
	if not link or not self:Active() then return nil end
	-- Answered before: kept until gear, level or Pawn's settings change (Forget).
	self:SyncMemory()   -- (2.2.0-beta1) and only the source in use's
	local known = P.memory[link]
	if known ~= nil and not fresh then return known end
	local answer, pending = ask(link, fresh)
	if pending then
		P.unknown = (P.unknown or 0) + 1   -- (returns nil, true below: "not yet", not "no")
		if P.inPass then
			P.passWaiting[link] = true
		else
			-- Newly waiting: check soon, whatever the pace for items waiting all along.
			local new = not P.waiting[link]
			P.waiting[link] = true
			self:ScheduleRecheck(new)
		end
		return nil, true
	end
	if not fresh then P.waiting[link] = nil end
	-- (a fresh safety check answers only itself; what icons show stays as remembered)
	if answer ~= nil and not fresh then
		if P.memory[link] ~= answer then
			P.answered = (P.answered or 0) + 1   -- (1.12.0-beta1) for the column, see P:Pass
			-- (1.12.0-beta5, the beta4 audit's B4-4) Learned outside a retry pass: a row's own fill asking about a new
			-- item, which Pawn answered at once. No pass follows an immediate answer, so nothing told the column, and a
			-- window sorted by it kept the item where "not known yet" had put it. One notice for the next frame.
			if not P.inPass then P:ColumnSoon() end
		end
		P.memory[link] = answer
	end
	return answer
end

-- (1.12.0-beta5, B4-4) The column is told that answers changed, once, on the next frame, however many rows learned
-- one in this frame. What it then does (Columns:Changed: the rows on screen, and a fresh sort for a window sorted by
-- the column) asks Pawn nothing new, since every answer it needs is remembered by then: it cannot start another.
function P:ColumnSoon()
	if P.columnQueued then return end
	P.columnQueued = true
	local function go()
		P.columnQueued = false
		if (P.answered or 0) ~= (P.answeredSeen or 0) then
			P.answeredSeen = P.answered
			if ns.Columns then ns.Columns:Changed("pawn") end
		end
	end
	if C_Timer and C_Timer.After then C_Timer.After(0, go) else go() end
end
-- (1.12.0-beta5, the beta4 audit's B4-3) Whether Pawn's column can show (Pawn present, initialised, its bag advisor
-- on) changing is a change to the windows' layout in its own right: the column leaves or joins the row. beta4 only
-- passed on answers changing, so with the list open the arrows followed the advisor's switch and the column did not
-- until something else redrew the window. Checked wherever that can change: Pawn's own refresh signal (its advisor
-- toggled), Pawn loading or finishing its start-up, login. The saved tick is not touched.
function P:CheckActive()
	local now = self:Active() and true or false
	local was = P.wasActive
	P.wasActive = now
	if was ~= nil and was ~= now and ns.Columns and ns.Columns.AvailabilityChanged then ns.Columns:AvailabilityChanged("pawn") end
end
-- (1.12.0-beta1) How much of an upgrade, for an item the source in use has already called one. (2.2.0-beta1) Sharpie's
-- Gear Judge and Forever Leveling BiS give it with the answer (kept by ask, above); Pawn is asked once more, through
-- its own two functions (SOURCES.pawn.amount). Asked once per item until the answers are forgotten (gear, level or the
-- source's settings changed).
-- Returns: a number in the source's own terms (see amountText), or true for an upgrade without one.
function P:Amount(link)
	if not link then return nil end
	local known = P.amount[link]
	if known ~= nil then return known or true end
	local out = false
	local k = self:Source()
	local src = k and SOURCES[k]
	if src and src.amount then
		local ok, v = pcall(src.amount, link)
		if ok and type(v) == "number" and v == v and v > 0 and v < math.huge then out = v end
	end
	P.amount[link] = out
	return out or true
end
-- (1.12.0-beta2, Shweep: "Think a small green up arrow beside this would be good", "Yes in the cell") The arrow the
-- icons carry, as a picture inside the cell's text, sized by the text itself (size 0), so it follows Text Size: the
-- game's own art when the client has it, Pawn's file otherwise, the same choice P:SetArt makes for the icons.
function P:ArrowMarkup()
	local kind = artKind()
	if kind == "atlas" then return "|A:" .. ARROW_ATLAS .. ":0:0|a" end
	if kind == "pawn" then return "|T" .. ARROW_FILE .. ":0|t" end
	return ("|T%s:0:0:0:0:64:64:0:64:0:64:%d:%d:%d|t"):format(OWN_FILE, GREEN[1] * 255, GREEN[2] * 255, GREEN[3] * 255)
end
-- The column's cell: the arrow and "+15%"; the arrow alone for an upgrade Pawn gives no number for (beta1 wrote
-- "Upgrade" there: the word and an arrow don't both fit); empty for anything that isn't an upgrade,
-- and nil ("not yet") while Pawn hasn't answered. It reads what the arrows already know (P.memory) and asks nothing:
-- every row that shows this cell is also decorated (P:Decorate), which does the asking, and a pass repaints the cell
-- when an answer comes in. Another character's saved items get nothing, as with the arrows.
function P:ColumnText(rec)
	if not rec or rec.empty or rec.cached or not rec.link or not self:Active() then return "" end
	self:SyncMemory()
	local up = P.memory[rec.link]
	if up == nil then return nil end
	if not up then return "" end
	local amount = self:Amount(rec.link)
	if type(amount) == "number" then
		-- (2.2.0-beta1) in the source's own terms: Pawn's "+15%", Sharpie's "+4.2%", Leveling BiS's points "+6.1"
		local k = self:Source()
		local src = k and SOURCES[k]
		local ok, text = pcall(src and src.amountText or SOURCES.pawn.amountText, amount)
		if ok and type(text) == "string" then return ("%s %s"):format(self:ArrowMarkup(), text) end
	end
	return self:ArrowMarkup()
end
-- Sorting by the column: bigger upgrades first, then upgrades without a number, then everything else.
function P:ColumnSort(rec)
	if not rec or rec.empty or rec.cached or not rec.link or not self:Active() then return 0 end
	self:SyncMemory()
	if not P.memory[rec.link] then return 0 end
	local amount = self:Amount(rec.link)
	if type(amount) == "number" then return 1 + amount end
	return 1
end

-- Registering with Pawn makes Pawn skip its own arrows on Blizzard's bags,
-- so BagSmith registers only while it stands in for them, and unregisters
-- when that's turned off (Pawn's arrows on Blizzard's bags come back).
function P:Register()
	local want = ns.db and ns.db.replaceBlizzardBags and true or false
	if want and not P.registered and type(_G.PawnRegisterThirdPartyBag) == "function" then
		local ok = pcall(_G.PawnRegisterThirdPartyBag, "BagSmith", { RefreshAll = function() P:OnPawnRefresh("registered") end })
		P.registered = ok and true or false
	elseif not want and P.registered and type(_G.PawnUnregisterThirdPartyBag) == "function" then
		pcall(_G.PawnUnregisterThirdPartyBag, "BagSmith")
		P.registered = false
	end
end

-- Pawn refreshed its bag arrows (scales or settings changed, gear
-- re-checked, its advisor toggled): forget every answer and repaint soon.
-- With the advisor off, the repaint hides the arrows.
function P:OnPawnRefresh(how)
	ns:Debug("Pawn: refresh from Pawn (%s; answers cleared)", how or "?")
	P:Forget()
	P:CheckActive()   -- (1.12.0-beta5, B4-3) its advisor may have been switched: the column follows
	P:ScheduleRecheck(true)
end
-- Pawn calls PawnBags:RefreshAll() on every reset (PawnResetBags) and when
-- its advisor is toggled; registered bag addons only hear the first, and
-- only while registered (BagSmith registers only while it replaces
-- Blizzard's bags). Hooking it hears both, in either bag mode.
function P:HookPawn()
	if P.hooked then return end
	local pb = _G.PawnBags
	if type(pb) == "table" and type(pb.RefreshAll) == "function" then
		hooksecurefunc(pb, "RefreshAll", function() P:OnSourceChanged("pawn", "Pawn's bags") end)
		P.hooked = "PawnBags:RefreshAll"
	elseif type(_G.PawnResetBags) == "function" then
		hooksecurefunc("PawnResetBags", function() P:OnSourceChanged("pawn", "Pawn's reset") end)
		P.hooked = "PawnResetBags"
	end
end

-- (2.2.0-beta1) Sharpie's Gear Judge and Forever Leveling BiS say when their answers may have changed (gear, level,
-- spec, their settings and bag switch, item data loading): SCORES_CHANGED and OnChanged, each documented for other
-- addons. Each is joined once, when the addon is there.
function P:HookSources()
	local a = sgjApi()
	if a and not P.sgjHooked and type(a.RegisterCallback) == "function" then
		local ok, joined = pcall(a.RegisterCallback, "SCORES_CHANGED", function() P:OnSourceChanged("sharpies", "Sharpie's Gear Judge") end)
		P.sgjHooked = ok and joined ~= false
	end
	local f = flbApi()
	if f and not P.flbHooked and type(f.OnChanged) == "function" then
		P.flbHooked = pcall(f.OnChanged, function() P:OnSourceChanged("flb", "Forever Leveling BiS") end)
	end
end
-- An upgrade source said its answers may have changed. Its switch may have moved, which can change the source
-- Automatic uses: then everything is forgotten and redrawn (P:CheckSource). The source in use: every answer is
-- forgotten and asked again, as Pawn's refresh always did. Another one: only what it told the helpers is forgotten,
-- and the helpers look again.
function P:OnSourceChanged(k, how)
	if P:CheckSource() then return end
	if k == P:Source() then return P:OnPawnRefresh(how) end
	P.others[k] = nil
	P:HelpersFollow()
end
-- The helpers' lists follow changed answers: the Loot Helper repaints, the Disenchant Helper looks again.
function P:HelpersFollow()
	local mr = ns.MakeRoom
	if mr and mr.frame and mr.frame:IsShown() then mr:Paint() end
	local de = ns.Disenchant
	if de and de.PawnPass then de:PawnPass() end
end
-- The source in use changed (the player's pick, an addon loading or switching its arrows on or off, one leaving): every
-- answer is forgotten, the windows redraw from the new one, the Upgrade column joins, leaves or changes, and the
-- helpers look again. True when it changed.
function P:CheckSource()
	local now = self:Source()
	if now == P.lastSource then return false end
	P.lastSource = now
	P:Forget()
	P:Words()
	P:CheckActive()
	if ns.ready then
		if ns.Columns and ns.Columns.AvailabilityChanged then ns.Columns:AvailabilityChanged("pawn") end
		if ns.RefreshViews then ns:RefreshViews(true) end
		P:ScheduleRecheck(true)
		P:HelpersFollow()
	end
	return true
end
-- The words that name the source in use: the Upgrade column's tooltip.
function P:Words()
	local def = ns.Columns and ns.Columns.defs and ns.Columns.defs.pawn
	local name = self:SourceName()
	if def then def.tip = name and P.COLUMN_TIP_FROM:format(name) or P.COLUMN_TIP end
end

-- (2.2.0-beta1, Shweep: "yes like pawn") What the Loot and Disenchant Helpers hold back: what ANY upgrade addon that
-- is on calls an upgrade, the source in use or not. The source in use answers from what its arrows know (P:IsUpgrade,
-- P:IsUpgradeLink); the others are asked here, their answers kept in P.others until they or the gear change. fresh:
-- every one asked now and nothing kept (right before a helper acts).
-- Returns true and the key of the source that said so; nil and the key of one that hasn't decided yet; or false.
function P:AnswerFrom(k, link, fresh)
	if k == self:Source() then return self:IsUpgradeLink(link, fresh) end
	if not self:SourceActive(k) then return false end
	local mem = P.others[k]
	if not mem then mem = {}; P.others[k] = mem end
	if not fresh and mem[link] ~= nil then return mem[link] end
	local a, pending = askFrom(k, link, fresh)
	if pending then return nil, true end
	if not fresh then mem[link] = a end
	return a
end
function P:HeldUpgradeLink(link, fresh)
	if not link then return false end
	local waiting
	for _, k in ipairs(self.ORDER) do
		if self:SourceActive(k) then
			local a = self:AnswerFrom(k, link, fresh)
			if a == true then return true, k end
			if a == nil then waiting = waiting or k end
		end
	end
	if waiting then return nil, waiting end
	return false
end
-- For an item in the bags (never another character's saved items). The source in use is asked through P:IsUpgrade,
-- what its arrow shows.
function P:HeldUpgrade(rec)
	if not rec or rec.empty or rec.cached or not rec.link then return nil end
	local waiting
	local using = self:Source()
	for _, k in ipairs(self.ORDER) do
		if self:SourceActive(k) then
			local a
			if k == using then a = self:IsUpgrade(rec) else a = self:AnswerFrom(k, rec.link) end
			if a == true then return true, k end
			if a == nil then waiting = waiting or k end
		end
	end
	if waiting then return nil, waiting end
	return false
end
function P:NameOf(k) return k and SOURCES[k] and SOURCES[k].name or L["Your upgrade addon"] end

------------------------------------------------------------------------
-- (2.2.0-beta1) More upgrade sources: one door, P:AddSource, which BagSmith.API 1.4's RegisterUpgradeSource opens to
-- other addons, as AH:AddSource is for prices (and with its lessons: a source added once BagSmith is ready joins at the
-- end of that frame; one whose function fails MAX_FAILS times is switched off at the end of that frame, until the next
-- reload, said once in chat; a frame's change reports make one refresh). A source added this way comes after those
-- before it, in Upgrade Source's list and on Automatic. Its words in the game are ours, naming it.
--   def: name, isUpgrade(details) -> true / false / nil ("not decided yet")[, percent], available() (optional)
------------------------------------------------------------------------
P.MAX_FAILS = 5
P.MAX_ADDED = 8
local addedCount = 0
local function plainName(s) return ((tostring(s or ""):gsub("[%c|]", " "):gsub("%%", "")):match("^%s*(.-)%s*$")):sub(1, 40) end
local function switchOff(d)
	if d.off then return end
	d.off = true
	-- (2.3.0-beta1, the plain-words pass, batch 2 #12)
	if ns.Print then ns:Print(L["%s kept failing to answer about upgrades, so BagSmith won't ask it again until you reload."], d.name) end
	P:CheckSource()
	P.others = {}
	P:HelpersFollow()
end
function P:Failed(d)
	d.fails = (d.fails or 0) + 1
	if d.fails >= P.MAX_FAILS and not d.failing then
		d.failing = true
		if C_Timer and C_Timer.After then C_Timer.After(0, function() switchOff(d) end) else switchOff(d) end
	end
end
function P:AddSource(key, def)
	local d = { name = plainName(def.name), fails = 0, addon = true }
	local answer = def.isUpgrade
	d.installed = function()
		if def.available then local ok, v = pcall(def.available); return ok and v and true or false end
		return true
	end
	d.on = function() return true end   -- its own switch is its own: it answers false while off
	d.ask = function(link)
		if d.off or d.failing then return nil, true end
		local details = { itemLink = link, itemID = tonumber(tostring(link):match("item:(%d+)")) }
		local up, pct = answer(details)   -- an error here is counted by askFrom (P:Failed)
		if up == nil then return nil, true end
		pct = tonumber(pct)
		return up == true, false, (up == true and pct and pct == pct and pct > 0 and pct < math.huge) and pct or nil
	end
	d.amountText = function(n) return ("+%.1f%%"):format(n) end
	d.offText = L["%s marks no upgrades for now."]:format(d.name)
	SOURCES[key] = d
	self.ORDER[#self.ORDER + 1] = key
	if ns.ready then
		d.joining = true
		local function join()
			d.joining = nil
			P:CheckSource()
			local SP = ns.SettingsPanel
			if SP and SP.frame and SP.frame:IsShown() and SP.Refresh then SP:Refresh() end
		end
		if C_Timer and C_Timer.After then C_Timer.After(0, join) else join() end
	end
	return d
end
-- BagSmith.API 1.4 (docs/API.md). No plugin registration is needed.
--   RegisterUpgradeSource(name, id, isUpgrade) -> true, or false if refused (said once in chat)
--     name       as players see it in Settings > Addon Sources > Gear Upgrades and the helpers' words (plain, 40 at most)
--     id         letters, digits, _ - . (40 at most). Upgrade Source saves it as "x:<id>".
--     isUpgrade(details) -> true, false or nil (not decided yet: asked again shortly)[, percent]
--                details: { itemLink = the item's link, itemID = its number or nil }
--                percent: optional, how much of an upgrade (4.2 is 4.2%), for the Upgrade column
--   UpgradesChanged(id) -> true, or false for an id that isn't registered: your answers changed (many calls in one
--     frame make one refresh).
--   IsUpgradeSourceInUse(id) -> whether it is the source BagSmith's arrows come from now.
local refusedSaid = {}
local function refuse(id, why)
	local k = tostring(id) .. "|" .. why
	if not refusedSaid[k] and ns.Print then
		refusedSaid[k] = true
		ns:Print("An addon's upgrade source (%s) couldn't be added: %s.", type(id) == "string" and id ~= "" and id or "no id", why)
	end
	return false
end
function P:RegisterAddon(name, id, isUpgrade)
	if type(name) ~= "string" or plainName(name) == "" or type(id) ~= "string" or id == "" or #id > 40 or not id:match("^[%w_%-%.]+$")
		or type(isUpgrade) ~= "function" then
		return refuse(id, "it needs a name, an id (letters, digits, _ - .) and isUpgrade")
	end
	local key = "x:" .. id
	if SOURCES[key] then return refuse(id, ("%q is already registered"):format(id)) end
	if addedCount >= self.MAX_ADDED then return refuse(id, ("BagSmith takes %d upgrade sources from other addons, and already has them"):format(self.MAX_ADDED)) end
	addedCount = addedCount + 1
	self:AddSource(key, { name = name, isUpgrade = isUpgrade })
	return true
end
local changeQueued, changed = false, {}
function P:UpgradesChangedFor(id)
	local key = type(id) == "string" and ("x:" .. id) or nil
	local d = key and SOURCES[key]
	if not (d and d.addon) then return false end
	changed[key] = true
	if changeQueued then return true end
	changeQueued = true
	local function go()
		changeQueued = false
		local keys = changed
		changed = {}
		for k in pairs(keys) do P:OnSourceChanged(k, SOURCES[k] and SOURCES[k].name) end
	end
	if C_Timer and C_Timer.After then C_Timer.After(0, go) else go() end
	return true
end
function P:InUse(id) return type(id) == "string" and self:Source() == ("x:" .. id) end
do
	local API = _G.BagSmith and _G.BagSmith.API
	local function args(first, ...) if first == API then return ... end return first, ... end
	if API then
		API.RegisterUpgradeSource = function(...) return P:RegisterAddon(args(...)) end
		API.UpgradesChanged = function(...) return P:UpgradesChangedFor((args(...))) end
		API.IsUpgradeSourceInUse = function(...) return P:InUse((args(...))) end
	end
end

function P:SetArt(tex)
	local kind = artKind()
	tex.bsArt = kind
	if kind == "atlas" then tex:SetAtlas(ARROW_ATLAS); tex:SetVertexColor(1, 1, 1); P.art = "atlas " .. ARROW_ATLAS
	elseif kind == "pawn" then tex:SetTexture(ARROW_FILE); tex:SetVertexColor(1, 1, 1); P.art = "Pawn's arrow texture"
	else tex:SetTexture(OWN_FILE); tex:SetVertexColor(GREEN[1], GREEN[2], GREEN[3]); P.art = "BagSmith's green chevron" end
end
-- (2.2.0-beta1) An arrow made before Pawn loaded (or after it went) takes the art there is now.
function P:FreshArt(tex)
	if tex and tex.bsArt ~= artKind() then self:SetArt(tex) end
end

-- On an item button: the arrow in Blizzard's corner (top-left), sized with
-- the icon; if the junk coin is there too, the arrow takes the top-right.
function P:Decorate(b, rec)
	local up, pending
	if rec then up, pending = self:IsUpgrade(rec) end
	-- Pawn hasn't answered yet ("not yet", not "no"): the same item keeps what
	-- it showed, so arrows don't blink while Pawn works; a button now showing
	-- a different item starts without one.
	if up == nil and pending and rec.link and b.pawnLink == rec.link then up = b.pawnUp end
	up = up and true or false
	-- /bs debug: an arrow appearing or going on the same item.
	if rec and rec.link and b.pawnLink == rec.link and (b.pawnUp or false) ~= (up and true or false) and ns.db and ns.db.debug then
		ns:Debug("Pawn: arrow %s on %s", up and "shown" or "hidden", rec.name or "?")
	end
	b.pawnLink, b.pawnUp = rec and rec.link, up and true or false
	if up and not b.pawnArrow then
		b.pawnArrow = b:CreateTexture(nil, "OVERLAY", nil, 6)
		self:SetArt(b.pawnArrow)
	end
	if not b.pawnArrow then return P:AfterDecorate(b) end
	b.pawnArrow:SetShown(up)
	if not up then return P:AfterDecorate(b) end
	self:FreshArt(b.pawnArrow)
	local icon = b.icon
	local w = icon and icon:GetWidth() or 24
	local s = math.max(10, math.floor((w > 0 and w or 24) * SIZE + 0.5))
	b.pawnArrow:SetSize(s, s)
	b.pawnArrow:ClearAllPoints()
	-- Bottom-left (1.1.0): the junk coin has the top-left, the item level the top-right, the count the
	-- bottom-right and the new-item dot the bottom center. The multi-set shield also uses the bottom-left
	-- (15 px in cells, 12 in rows, at -2,-2 with its count to the right): when it shows, the arrow sits
	-- directly on the shield's top edge, and it shrinks to the room there is above the shield, so it never
	-- overlaps the shield and never leaves its cell or its row (a list row's icon is centered in the row,
	-- so the row's margin above the icon counts). Compact rows get a smaller arrow rather than one that
	-- spills into the row above.
	-- (1.5.0) the icon corners give a corner to one mark at a time, in both views: no stacking above the shield
	local shield = false
	if shield then
		local shieldTop = (b.linkMark:GetHeight() or 15) - 2
		local h = (icon and icon:GetHeight()) or w
		if not h or h <= 0 then h = w end
		local limit = h
		if b.mode == "row" then
			local rowH = b.GetHeight and b:GetHeight() or h
			if rowH and rowH > h then limit = h + (rowH - h) / 2 end
		end
		local avail = math.floor(limit - shieldTop)
		if avail < s then s = math.max(6, avail) end
		b.pawnArrow:SetSize(s, s)
		b.pawnArrow:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 1, shieldTop)
	else
		b.pawnArrow:SetPoint("BOTTOMLEFT", icon, "BOTTOMLEFT", 1, 1)
	end
	P:AfterDecorate(b)
end
-- (1.5.0) when Pawn answers later (not during a fill), the icon corners decide again what shows where
function P:AfterDecorate(b)
	if ns.Corners and not b.inFill and (b.mode == "cell" or b.mode == "row") then ns.Corners:Apply(b) end
end
-- On a plain icon texture (the Loot Helper's rows).
function P:DecorateIcon(holder, icon, up)
	if up and not holder.pawnArrow then
		holder.pawnArrow = holder:CreateTexture(nil, "OVERLAY", nil, 6)
		self:SetArt(holder.pawnArrow)
	end
	if not holder.pawnArrow then return end
	holder.pawnArrow:SetShown(up and true or false)
	if up then
		self:FreshArt(holder.pawnArrow)
		local w = icon:GetWidth() or 18
		local s = math.max(8, math.floor((w > 0 and w or 18) * 0.6 + 0.5))
		holder.pawnArrow:SetSize(s, s)
		holder.pawnArrow:ClearAllPoints(); holder.pawnArrow:SetPoint("TOPLEFT", icon, "TOPLEFT", -1, 1)
	end
end
function P:AddTooltipLines() end   -- Pawn adds its own

-- (1.12.0-beta1) The Pawn column. Listed in Bag Columns and Bank Columns whether or not Pawn is installed (greyed
-- without it, as AH Price is without a price addon), and unticked until the player ticks it.
-- (1.12.0-beta2, Shweep on beta1's sentence: "This is far too long.."; his pick of three)
-- (2.2.0-beta1) the column is Upgrade now, from the source in use (its key stays "pawn": nobody's columns change)
-- (Shweep's pick of 1.12.0-beta2, "Pawn's upgrade amount.", for whichever addon is in use)
P.COLUMN_TIP = L["The upgrade amount."]
P.COLUMN_TIP_FROM = L["%s's upgrade amount."]
P.INSTALL_HINT = L["Shows when Pawn, Sharpie's Gear Judge or Forever Leveling BiS is installed."]
if ns.Columns then
	ns.Columns:Register("pawn", {
		-- (2.2.0-beta1) "Upgrade", from the source in use: the column a player ticked as Pawn's stays ticked
		label = L["Upgrade"], owner = "Upgrade", width = 64, numeric = true,   -- (beta2: 58 before the arrow; room for the arrow and "+250%")
		color = { 0.1, 1, 0.1 },   -- the game's green, as Pawn's own upgrade lines are
		text = function(rec) return P:ColumnText(rec) end,
		sort = function(rec) return P:ColumnSort(rec) end,
		available = function()
			P:Words()   -- (2.2.0-beta1) the tip names the addon in use now, however it came to be in use
			if not P:Present() then return false, P.INSTALL_HINT end
			if not P:Active() then
				local k = P:Source()
				return false, SOURCES[k] and (SOURCES[k].columnOff or SOURCES[k].offText) or P.INSTALL_HINT
			end
			return true
		end,
		tip = P.COLUMN_TIP,
	})
end

ns:OnSignal("ADDON_READY", function()
	-- Gear changes change what's an upgrade.
	ns:On("PLAYER_EQUIPMENT_CHANGED", function() if P:Present() then P:AfterGearChange(); ns:RefreshViews(true) end end)
	ns:On("EQUIPMENT_SWAP_FINISHED", function() if P:Present() then P:AfterGearChange() end end)
	-- A new level can make items usable (and upgrades) that weren't.
	ns:On("PLAYER_LEVEL_UP", function() if P:Present() then P:AfterGearChange(); ns:RefreshViews(true) end end)
	-- Pawn is an optional dependency, so it normally loads first; if not, register when it does.
	-- (2.2.0-beta1) and the other upgrade addons, the same way; the source in use is noted (P.lastSource) so a change
	-- of it is seen
	P:Register(); P:HookPawn(); P:HookSources(); P:CheckActive()
	P.lastSource = P:Source(); P:Words()
	local LOADS = { Pawn = true, SharpiesGearJudge = true, ForeverLevelingBiS = true }
	ns:On("ADDON_LOADED", function(name)
		if LOADS[name] then P:Register(); P:HookPawn(); P:HookSources(); P:CheckActive(); P:CheckSource() end
	end)
	ns:On("PLAYER_LOGIN", function() P:Register(); P:HookPawn(); P:HookSources(); P:CheckActive(); P:CheckSource() end)
	ns:OnSignal("SETTINGS_CHANGED", function(key)
		if key == nil or key == "replaceBlizzardBags" then P:Register() end
		if key == nil or key == "upgradeSource" then P:CheckSource() end
	end)
end)
