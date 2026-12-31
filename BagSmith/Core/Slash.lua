--[[
	BagSmith - Core/Slash.lua
	/bagsmith and /bs commands.
--]]

local ADDON, ns = ...
-- (2.8.0-beta1) What a player asks for is in the language in use; what is read out for a bug report (check, dump, perf,
-- cpu, questlog, corners, flicker) stays in English, for whoever reads the report.
local L = ns.L

local function dump()
	ns:Scan()
	ns:Print("Client: interface %d, build %s, game %s, forever=%s", ns.interface, tostring(ns.build),
		tostring(ns.gameToken), tostring(ns.isForever))
	ns:Print("Bags: %s  reagent slot=%s  keyring=%s", table.concat(ns.BAGS, ","),
		tostring(ns.HAS_REAGENT_SLOT), tostring(ns.KEYRING))
	for _, bag in ipairs(ns.BAGS) do
		local info = ns.bagInfo[bag]
		if info then
			ns:Print("  bag %d %s: %d slots, %d free, family 0x%X", bag, info.name, info.size, info.free, info.family)
		end
	end
	ns:Print("Items (bag/slot  id  class/subclass  instant  quest  reagent  category  name):")
	for _, rec in ipairs(ns.items) do
		local ic, is = "?", "?"
		if C_Item.GetItemInfoInstant then
			local ok, _, _, _, _, _, a, b = pcall(C_Item.GetItemInfoInstant, rec.itemID)
			if ok then ic, is = tostring(a), tostring(b) end
		end
		ns:Print("  %d/%d  %d  %s/%s  %s/%s  %s  %s  %s  %s x%d", rec.bag, rec.slot, rec.itemID, tostring(rec.classID), tostring(rec.subclassID),
			ic, is, rec.isQuest and "quest" or "-", rec.isCraftingReagent and "reagent" or "-", tostring(rec.cat), rec.name, rec.count)
	end
	if ns.pendingInfo then
		ns:Print("Some item data is still loading. Run the dump again in a moment.")
	end
end

-- Research for gear sets: what this client offers for saving and swapping
-- gear and for making macros. Read only; changes nothing. Listed by /bs check.
local probe   -- one frame, made on first use, only to ask whether an event exists
local function eventExists(event)
	if C_EventUtils and type(C_EventUtils.IsEventValid) == "function" then
		local ok, valid = pcall(C_EventUtils.IsEventValid, event)
		if ok then return valid and true or false end
	end
	probe = probe or CreateFrame("Frame")
	local ok = pcall(probe.RegisterEvent, probe, event)
	if ok then pcall(probe.UnregisterEvent, probe, event) end
	return ok
end
local function yesNo(v) return v and "yes" or "no" end
local function listed(names, test)
	local out = {}
	for _, name in ipairs(names) do out[#out + 1] = name .. " " .. yesNo(test(name)) end
	return table.concat(out, ", ")
end
local function isGlobalFn(name) return type(_G[name]) == "function" end
local function wornGuid()
	if not (ItemLocation and type(ItemLocation.CreateFromEquipmentSlot) == "function" and C_Item and type(C_Item.GetItemGUID) == "function") then
		return "can't tell (no ItemLocation:CreateFromEquipmentSlot)"
	end
	if type(GetInventoryItemID) ~= "function" then return "can't tell (no GetInventoryItemID)" end
	for slot = 1, 19 do
		if GetInventoryItemID("player", slot) then
			local okL, loc = pcall(ItemLocation.CreateFromEquipmentSlot, ItemLocation, slot)
			if not okL then return ("no (slot %d: location error)"):format(slot) end
			local okG, guid = pcall(C_Item.GetItemGUID, loc)
			return (okG and guid) and ("yes (slot %d)"):format(slot) or ("no (slot %d)"):format(slot)
		end
	end
	return "nothing worn to test"
end
function ns.GearResearch()
	local out = {}
	local ES = _G.C_EquipmentSet
	if type(ES) == "table" then
		local missing = {}
		for _, fn in ipairs({ "GetEquipmentSetIDs", "GetEquipmentSetInfo", "CreateEquipmentSet", "SaveEquipmentSet",
			"UseEquipmentSet", "PickupEquipmentSet", "CanUseEquipmentSets" }) do
			if type(ES[fn]) ~= "function" then missing[#missing + 1] = fn end
		end
		local canUse, count = "unknown", "unknown"
		if type(ES.CanUseEquipmentSets) == "function" then
			local ok, v = pcall(ES.CanUseEquipmentSets); canUse = ok and yesNo(v) or "error"
		end
		if type(ES.GetNumEquipmentSets) == "function" then
			local ok, v = pcall(ES.GetNumEquipmentSets); count = ok and tostring(v) or "error"
		end
		out[#out + 1] = ("Gear sets (research): C_EquipmentSet found   Missing: %s   Can use sets: %s   Sets saved: %s"):format(
			#missing > 0 and table.concat(missing, ", ") or "none", canUse, count)
	else
		out[#out + 1] = "Gear sets (research): C_EquipmentSet not found"
	end
	local slash
	for k, v in pairs(_G) do
		if type(k) == "string" and type(v) == "string" and k:find("^SLASH_") and v:lower() == "/equipset" then slash = (k:gsub("%d+$", "")); break end
	end
	local window
	for _, name in ipairs({ "PaperDollEquipmentManagerPane", "GearManagerDialog", "GearManagerDialogPopup" }) do
		if _G[name] then window = name; break end
	end
	if not window and type(_G.PaperDollFrame) == "table" and _G.PaperDollFrame.EquipmentManagerPane then window = "PaperDollFrame.EquipmentManagerPane" end
	out[#out + 1] = ("  /equipset command: %s   Equipment Manager window: %s"):format(slash and ("found (" .. slash .. ")") or "not found", window or "not found")
	local equippable = (C_Item and type(C_Item.IsEquippableItem) == "function") or isGlobalFn("IsEquippableItem")
	out[#out + 1] = ("  Equipping: %s, IsEquippableItem %s   GUIDs of worn items: %s"):format(
		listed({ "EquipItemByName", "PickupInventoryItem", "EquipCursorItem", "AutoEquipCursorItem", "GetInventoryItemsForSlot" }, isGlobalFn),
		yesNo(equippable), wornGuid())
	out[#out + 1] = ("  Gear events: %s"):format(listed({ "PLAYER_EQUIPMENT_CHANGED", "EQUIPMENT_SWAP_PENDING", "EQUIPMENT_SWAP_FINISHED", "EQUIPMENT_SETS_CHANGED" }, eventExists))
	local inUse = ""
	if isGlobalFn("GetNumMacros") then
		local ok, account, char = pcall(GetNumMacros)
		if ok then
			inUse = ("   In use: account %s of %s, character %s of %s"):format(tostring(account), tostring(_G.MAX_ACCOUNT_MACROS or "?"),
				tostring(char), tostring(_G.MAX_CHARACTER_MACROS or "?"))
		end
	end
	out[#out + 1] = ("  Macros: %s%s"):format(listed({ "CreateMacro", "EditMacro", "PickupMacro", "GetMacroInfo", "GetMacroIcons" }, isGlobalFn), inUse)
	return out
end

local commands = {
	de = function() if ns.Disenchant then ns.Disenchant:Toggle() end end,
	disenchant = function() if ns.Disenchant then ns.Disenchant:Toggle() end end,
	toggle = function() ns.Window:Toggle() end,
	-- (1.6.0) items in your bags that begin a quest you haven't accepted (the Quest Starter mark)
	quest = function()
		local found = {}
		for _, rec in ipairs(ns.items or {}) do if rec.questStart then found[#found + 1] = rec.link or rec.name or "?" end end
		if #found == 0 then ns:Print(L["No item in your bags begins a quest you haven't accepted."])
		else ns:Print(L["Items that begin a quest: %s"], table.concat(found, ", ")) end
	end,
	settings = function() ns.SettingsPanel:Toggle() end,
	currency = function() ns.Window:Show(); ns.Drawer:Toggle() end,
	show = function() ns.Window:Show() end,
	hide = function() ns.Window:Hide() end,
	dump = dump,
	reset = function()
		ns:ResetSettings()
		ns:Print(L["Settings reset to defaults."])
	end,
	-- (1.5.0-beta9) what this client reports for consumables: the game's consumable types, the names it uses for
	-- eating and drinking, and each consumable in your bags with its type, use spell and where BagSmith puts it
	consumables = function()
		ns:Print("Consumable types this client reports:")
		local parts = {}
		for i = 0, 12 do
			-- (1.5.0-beta10) newer clients keep this lookup under C_Item
			local get = (C_Item and C_Item.GetItemSubClassInfo) or GetItemSubClassInfo
			local name = get and get(ns.ITEM_CLASS.Consumable, i)
			if name and name ~= "" then parts[#parts + 1] = ("%d %s"):format(i, name) end
		end
		ns:Print("  %s", #parts > 0 and table.concat(parts, ", ") or "(none reported)")
		local food = (GetSpellInfo and GetSpellInfo(ns.FOOD_SPELL_ID)) or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(ns.FOOD_SPELL_ID))
		local drink = (GetSpellInfo and GetSpellInfo(ns.DRINK_SPELL_ID)) or (C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(ns.DRINK_SPELL_ID))
		ns:Print("  Eating is called %q, drinking %q.", tostring(food or "(unknown)"), tostring(drink or "(unknown)"))
		local seen, n = {}, 0
		for _, rec in ipairs(ns.items or {}) do
			if rec.itemID and rec.classID == ns.ITEM_CLASS.Consumable and not seen[rec.itemID] then
				seen[rec.itemID] = true; n = n + 1
				local spell, spellID = ns:ItemUseSpell(rec.itemID)
				ns:Print("  %s: type %s (%s), use spell %s%s, kind %s, section %s", rec.name or "?", tostring(rec.subclassID), rec.itemSubType or "?",
					tostring(spell or "(not loaded)"), spellID and (" " .. spellID) or "", tostring(ns:ConsumableKind(rec) or "(waiting)"), ns.Sections and ns.Sections:Label(rec.cat) or tostring(rec.cat))
			end
		end
		if n == 0 then ns:Print("  No consumables in your bags right now.") end
	end,
	-- (1.7.0-beta8) what this client reports for your quest log, as the Loot Helper reads it (the beta7 audit asked
	-- whether quests here always have an ID and always answer): each quest listed, its ID, how its objectives were read
	-- and the items it asks for; whether the reading was complete; and which quest functions the client has
	questlog = function()
		local MR = ns.MakeRoom
		if not MR then return end
		local function has(t, k) return t and type(t[k]) == "function" and "yes" or "no" end
		ns:Print("Quest log, as the Loot Helper reads it:")
		ns:Print("  Functions: GetQuestLogLeaderBoard %s, C_QuestLog.GetQuestObjectives %s, C_QuestLog.GetInfo %s, C_QuestLog.IsOnQuest %s",
			has(_G, "GetQuestLogLeaderBoard"), has(C_QuestLog, "GetQuestObjectives"), has(C_QuestLog, "GetInfo"), has(C_QuestLog, "IsOnQuest"))
		local report = {}
		local needs, complete, collapsed, lines = MR:QuestObjectives(report)
		-- (1.7.4-beta2) Forever has only C_QuestLog's count (its second answer is the quests)
		local quests = select(3, pcall(GetNumQuestLogEntries or (C_QuestLog and C_QuestLog.GetNumQuestLogEntries) or function() end))
		ns:Print("  %s lines, %s quests by the log's own count; %s", tostring(lines or "?"), tostring(quests or "?"),
			collapsed and "some headings are collapsed (their quests aren't listed)" or "no heading collapsed")
		local how = { log = "read from the quest log", C_QuestLog = "read through C_QuestLog", none = "nothing to read it with" }
		for _, r in ipairs(report) do
			if r.failed then ns:Print("  Line %d: couldn't be read", r.line)
			else
				local items = r.texts and (#r.texts > 0 and table.concat(r.texts, ", ") or "no items") or "?"
				ns:Print("  %s (%s): %s; %s", r.title, r.questID and ("quest " .. r.questID) or "no quest ID", r.via and how[r.via] or "couldn't be read", items)
			end
		end
		if #report == 0 then ns:Print("  No quests listed.") end
		ns:Print("  Reading %s. Items kept for quests: %d.", complete and "complete" or "incomplete (the Loot Helper offers nothing until it can read your quests)", #needs)
		if C_QuestLog and type(C_QuestLog.GetNumQuestLogEntries) == "function" and type(C_QuestLog.GetInfo) == "function" then
			local okN, m = pcall(C_QuestLog.GetNumQuestLogEntries)
			local count, ids = 0, 0
			for i = 1, (okN and tonumber(m) or 0) do
				local okI, info = pcall(C_QuestLog.GetInfo, i)
				if okI and type(info) == "table" and not info.isHeader then count = count + 1; if MR.QuestID(info.questID) then ids = ids + 1 end end   -- (1.7.0-beta9, the beta8 audit's F1) the reader's rule
			end
			ns:Print("  C_QuestLog lists %d quests, %d with an ID.", count, ids)
		end
	end,
	-- (1.5.0-beta4) every icon-corner mark, where it is, and anything wrong with it
	corners = function() if ns.Corners then ns.Corners:Report() end end,
	-- (2.5.0-beta7) for a tester: what of the game's controller, bag and character state an add-on has marked
	taint = function() if ns.Controller and ns.Controller.TaintReport then ns.Controller:TaintReport() end end,
	debug = function()
		ns.db.debug = not ns.db.debug
		ns:Print("Debug output %s.", ns.db.debug and "on" or "off")
	end,
	sort = function(arg)
		-- (2.5.0-beta3, Shweep: "Rarity everywhere") rarity, the word players read; quality, the setting's own value, still works
		local key = (arg == "rarity") and "quality" or arg
		if ns:Set("sort", key) then
			ns:Print(L["Sorting by %s."], key == "quality" and L["rarity"] or arg)
		else
			ns:Print(L["Sort options: rarity, name, ilvl, newest, oldest."])
		end
	end,
	scale = function(arg)
		local n = tonumber(arg)
		if n and ns:Set("scale", n) then
			ns:Print(L["Scale set to %.2f."], ns.db.scale)
		else
			ns:Print(L["Usage: /bs scale 0.5 to 1.5"])
		end
	end,
	blizzard = function()
		ns:Set("replaceBlizzardBags", not ns.db.replaceBlizzardBags)
		ns:Print(L["Opening with the bag keybind: %s."], ns.db.replaceBlizzardBags and L["on"] or L["off"])
	end,
	profile = function(arg)
		local sub, name = (arg or ""):match("^(%S*)%s*(.-)$")
		sub = (sub or ""):lower()
		local P = ns.Profiles
		if sub == "" or sub == "list" then
			ns:Print(L["Active profile: %s"], ns.profileName)
			ns:Print(L["Profiles: %s"], table.concat(P:List(), ", "))
			ns:Print(L["Usage: /bs profile use <name> | copy <name> | delete <name> | reset"])
		elseif sub == "use" then
			local ok, err = P:Use(name)
			ns:Print(ok and L["Now using profile %s."]:format(ns.profileName) or err)
		elseif sub == "copy" then
			local ok, err = P:CopyFrom(name)
			ns:Print(ok and L["Copied %s into %s."]:format(name, ns.profileName) or err)
		elseif sub == "delete" then
			local ok, err = P:Delete(name)
			ns:Print(ok and L["Deleted profile %s."]:format(name) or err)
		elseif sub == "reset" then
			P:Reset()
			ns:Print(L["Profile %s reset to defaults."], ns.profileName)
		else
			ns:Print(L["Usage: /bs profile use <name> | copy <name> | delete <name> | reset | list"])
		end
	end,
	quiet = function()
		ns:Set("quiet", not ns.db.quiet)
		ns:Print(ns.db.quiet and L["Startup message off."] or L["Startup message on."])
	end,
	check = function()
		ns:Print("--- BagSmith self check ---")
		ns:Print("Version %s, interface %d, build %s, game token %s", ns.version, ns.interface, tostring(ns.build), tostring(ns.gameToken))
		ns:Print("Detected as Forever: %s", tostring(ns.isForever))
		ns:Print("Settings loaded: %s   Profile: %s", tostring(ns.loaded), tostring(ns.profileName))
		ns:Print("Window built: %s   Buttons: %d   Ready: %s", tostring(ns.Window and ns.Window.main ~= nil),
			ns.Buttons and #ns.Buttons.all or 0, tostring(ns.ready))
		ns:Print("Items scanned: %d   Bank items: %d   At bank: %s", #ns.items, #ns.bankItems, tostring(ns.atBank))
		ns:Print("Replacing Blizzard bags: %s   Hooks installed: %s", tostring(ns.db.replaceBlizzardBags), tostring(ns.Hooks and ns.Hooks.installed))
		ns:Print("Errors so far: %d", ns.errors or 0)
		-- (2.0.0-beta17) files an update added that this game has not read yet (it needs a restart, not a /reload)
		local unread = ns.LoadCheck and ns.LoadCheck:Missing() or {}
		ns:Print("Files not read: %s", #unread > 0 and table.concat(unread, ", ") or "none")
		if ns.Locale then ns:Print("Language: %s", ns.Locale:Line()) end   -- (2.8.0-beta1)
		if ns.Tutorials then ns:Print("Blizzard's reagent bag tip: %s", ns.Tutorials:Status()) end
		ns:Print("Item tooltip placement: %s", type(_G.ContainerFrameItemButton_CalculateItemTooltipAnchors) == "function"
			and "Blizzard's anchor calculation" or "BagSmith's copy of Blizzard's rule (left of items on the right half of the screen)")
		ns:Print("Item GUIDs available: %s   RemoveNewItem: %s", tostring(ns.hasGuids or false), tostring(C_NewItems and type(C_NewItems.RemoveNewItem) == "function"))
		ns:Print("Bank bag %s, bank bags %d, keyring %s (candidate %s)", ns.BANK and tostring(ns.BANK) or "tabs only", ns.NUM_BANK_BAGS,
			tostring(ns.KEYRING), tostring(ns.startup.keyringCandidate))
		if ns.Bank then
			local buy = ns.Bank.supported and ns.Bank:BlizzardPurchaseButton() or nil
			ns:Print("Bank: %s API   Replacing: %s   Purchase button: %s", ns.Bank.backend, tostring(ns.Bank:Replacing()),
				buy and (ns.Bank.pickedName or "found") or "not found (buying opens Blizzard's bank)")
		end
		local missing = {}
		for _, name in ipairs({ "C_Container", "C_Item", "ContainerFrameItemButtonTemplate check", "ToggleAllBags", "ToggleBackpack" }) do
			if name:find("template") or name:find("check") then
				local ok = pcall(CreateFrame, "ItemButton", nil, UIParent, "ContainerFrameItemButtonTemplate")
				if not ok then missing[#missing + 1] = "ContainerFrameItemButtonTemplate" end
			elseif _G[name] == nil then missing[#missing + 1] = name end
		end
		-- Bag windows: what BagSmith wants, and what's actually on screen.
		local W = ns.Window
		if W and W.bagViews then
			local sb, sr = ns.SessionWindows()
			ns:Print("Bag windows: switched on %s   Reagent window %s   Bags window open %s   Tab %s%s", sb and "yes" or "no", sr and "yes" or "no",
				(W.main and W.main:IsShown()) and "yes" or "no", tostring(ns.ui.sheet), ns.ui.owner and "   (browsing another character)" or "")
			local sw, sh = UIParent:GetWidth(), UIParent:GetHeight()
			local bags = {}
			for _, bag in ipairs(ns.BAGS) do if bag ~= ns.KEYRING then bags[#bags + 1] = bag end end
			table.sort(bags)
			for _, bag in ipairs(bags) do
				local v = rawget(W.bagViews, bag)   -- (1.6.2-beta1) windows are built the first time they open
				local size = ns.bagInfo[bag] and ns.bagInfo[bag].size or 0
				if not v then ns:Print("  %s: %d slots, not opened yet this session", ns:BagName(bag), size) end
				local f = v and v.frame
				if f then
					local l, b, w, h = f:GetLeft(), f:GetBottom(), f:GetWidth() or 0, f:GetHeight() or 0
					local s = (f.GetEffectiveScale and f:GetEffectiveScale() or 1) / (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1)
					local onScreen = l and b and (l * s + w * s > 0) and (l * s < sw) and (b * s + h * s > 0) and (b * s < sh)
					ns:Print("  %s: %d slots, %s, %dx%d, %s%s", ns:BagName(bag), size, f:IsShown() and "shown" or "hidden", w, h,
						l and (onScreen and "on screen" or "|cffff6060off screen|r") or "not placed yet",
						(ns.ui.closedBags and ns.ui.closedBags[bag]) and ", closed with its X" or "")
				end
			end
		end
		local J = ns.Junk
		local marks = 0; for _ in pairs(J:Marks()) do marks = marks + 1 end
		ns:Print("Sell Junk + Mark as Junk: watching Blizzard's sale %s   marked items %d   needs a click %s", tostring(J.hooked and true or false), marks, tostring(J.needsClick and true or false))
		ns:Print("Junk art: coin on items %s; Sell Marked button %s", tostring(J.coinArt), tostring(J.pouchArt or "not shown yet"))
		ns:Print("Item tooltip lines added through: %s", tostring(ns.Buttons.tooltipHook or "none"))
		-- (2.2.0-beta1) the upgrade source in use, and every upgrade addon there with its switch
		do
			local P, there = ns.Pawn, {}
			for _, k in ipairs(P.ORDER) do
				if P:Installed(k) then there[#there + 1] = ("%s (%s)"):format(P.SOURCES[k].name, P:SourceActive(k) and "on" or "off") end
			end
			ns:Print("Upgrade source: %s (picked: %s)   installed: %s   arrow art %s", P:SourceName() or "none", tostring(ns.db.upgradeSource or "auto"),
				#there > 0 and table.concat(there, ", ") or "none", tostring(P.art or "not used yet"))
		end
		for _, line in ipairs(ns.GearResearch()) do ns:Print("%s", line) end
		if ns.GearSets and ns.GearSets:Available() then
			local names = {}
			for _, set in ipairs(ns.GearSets:Rebuild()) do names[#names + 1] = ("%s (%d)"):format(set.name, ns.GearSets:Count(set)) end
			ns:Print("Gear sets: %d%s   Shown as sections: %s", #names, #names > 0 and (": " .. table.concat(names, ", ")) or "", ns.GearSets:Showing() and "yes" or "no")
		end
		-- (1.9.6) the realm this character is filed under, and whether the game or BagSmith's own records gave it
		local realm, from = ns:RealmSource()
		ns:Print("Realm: %s", realm and ("%s (from %s)"):format(realm, from or "?") or "not known yet")
		ns:Print("Missing APIs: %s", #missing > 0 and table.concat(missing, ", ") or "none")
		ns:Print("Events this client does not have: %s", #ns.skippedEvents > 0 and table.concat(ns.skippedEvents, ", ") or "none")
		if not ns.ready then ns:Print("|cffff6060Not ready. Type /console scriptErrors 1 and /reload to see the error.|r") end
	end,
	errors = function()
		local log = ns.errorLog or {}
		if #log == 0 then ns:Print("No errors recorded this session."); return end
		for i, e in ipairs(log) do ns:Print("%d. %s", i, e) end
	end,
	skincheck = function() ns.Classic:Report() end,
	-- (1.8.0-beta13; learned from Guildy's /guildy cpu) What the game says BagSmith costs per frame, over a few
	-- seconds: scroll, open windows or loot meanwhile to measure that. The client's own addon profiler
	-- (C_AddOnProfiler, the numbers the game's addon list shows), read once a frame; nothing is changed.
	cpu = function(arg) ns:CpuProbe(tonumber(arg)) end,
	perf = function() ns:PerfProbe() end,   -- (2.6.0-beta2)
	flicker = function() ns:FlickerWindow() end,   -- (2.7.4-beta1; not in help) what the bags window did lately, View:TraceText
	-- What's New. "reset" and "reset skipped" are for testing (not in help).
	new = function(rest)
		rest = tostring(rest or ""):lower()
		if rest:match("^reset") then
			ns.WhatsNew:ResetForTesting(rest:find("skipped") ~= nil)
			-- (1.8.0-beta20) and Settings' NEW tags come back, as just after an update
			if ns.SettingsPanel and ns.SettingsPanel.ResetNewForTesting then ns.SettingsPanel:ResetNewForTesting() end
			ns:Print("What's New will show the next time you open your bags, and Settings shows its NEW tags again.")
		else
			ns.WhatsNew:ShowLatest()
		end
	end,
	help = function()
		ns:Print(L["Commands: %s"], "/bs toggle | settings | currency | check | errors | dump | sort <mode> | scale <n> | profile ... | reset | debug | corners | consumables | questlog | quiet | blizzard | skincheck | new | cpu")
	end,
}

-- (2.7.4-beta1) /bs flicker: what the bags window did lately (View:TraceText, Frames/Scroll.lua), all on one screen, to
-- photograph or copy: chat scrolls it away, and on a handheld can't be read back.
function ns:FlickerWindow()
	local main = ns.Window and ns.Window.main
	if not (main and main.TraceText) then return end
	local f = ns.flickerWindow
	if not f then
		f = CreateFrame("Frame", "BagSmithFlicker", UIParent, "BackdropTemplate")
		if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end
		f:SetSize(700, 600); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
		f:SetPoint("CENTER")
		f:SetMovable(true); f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
		f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 14, -12)
		f.title:SetText("What Your Bags Window Did")
		f.edit = CreateFrame("EditBox", nil, f)
		f.edit:SetMultiLine(true); f.edit:SetAutoFocus(false); f.edit:SetFontObject(GameFontHighlightSmall)   -- small: all of it on one screen
		f.edit:SetPoint("TOPLEFT", 14, -38); f.edit:SetPoint("BOTTOMRIGHT", -14, 42)
		f.edit.bsNoTyping = true
		f.edit:SetScript("OnEscapePressed", function() f:Hide() end)
		f.edit:SetScript("OnTextChanged", function(e, user) if user and f.text and e:GetText() ~= f.text then e:SetText(f.text) end end)
		f.close = ns.TextButton(f, "Close", 80, function() f:Hide() end); f.close:SetHeight(22); f.close:SetPoint("BOTTOMRIGHT", -12, 12)
		f.hint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); f.hint:SetPoint("BOTTOMLEFT", 14, 18)
		f.hint:SetText("Take a photo of this, or click in the text and copy it.")
		ns.Skins:Register(f, function(fr)
			ns.Skins:ApplyBackdrop(fr); local s = ns.Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
			fr.title:SetTextColor(unpack(s.heading)); fr.hint:SetTextColor(unpack(s.muted)); if fr.edit.SetTextColor then fr.edit:SetTextColor(unpack(s.text)) end
		end)
		f:Hide()
		if ns.CloseOnEscape then ns:CloseOnEscape(f, function() f:Hide() end) end
		ns.flickerWindow = f
	end
	f.text = main:TraceText()
	f.edit:SetText(f.text)
	f:Show()
end

do local names = {}; for n in pairs(commands) do names[#names + 1] = n end; if ns.API then ns.API:ReserveCommands(names) end end
SLASH_BAGSMITH1 = "/bagsmith"
SLASH_BAGSMITH2 = "/bs"
-- (2.6.0-beta2, Shweep: "slightly worried about what you mentioned w/ AH data and load times, how bad is that really?")
-- /bs perf: how long BagSmith takes to read your bags once and to draw your bags window (PERF_DRAWS times), with the
-- auction prices' share of each drawing apart: the time the price addon took to answer, and how many items it was
-- asked about. Only measures, by the game's own clock (debugprofilestop): nothing is changed or saved.
ns.PERF_DRAWS = 5
function ns:PerfProbe()
	local clock = rawget(_G, "debugprofilestop")
	if type(clock) ~= "function" then ns:Print("This version of the game has no timer, so /bs perf can't measure."); return end
	if InCombatLockdown and InCombatLockdown() then ns:Print("Not in combat. Try again once combat ends."); return end
	local V = ns.Window and ns.Window.main
	if not (V and V.frame and V.frame:IsShown()) then ns:Print("Open your bags first, then type /bs perf again."); return end
	local AH = ns.AH
	local priceMs, asked = 0, 0
	local realPrice, realFrom = AH and AH.Price, AH and AH.PriceFrom
	local function timed(real)
		return function(self, ...)
			local t = clock()
			local p = real(self, ...)
			priceMs, asked = priceMs + (clock() - t), asked + 1
			return p
		end
	end
	if realPrice then AH.Price = timed(realPrice) end
	if realFrom then AH.PriceFrom = timed(realFrom) end
	local scanMs, total, peak, draws = 0, 0, 0, 0
	local light, lightN, lightWhy = 0, 0, nil
	local mouseFrame, mouseHad
	-- (2.6.0-beta6, Shweep: "yes add the split") where a refill's time goes: listing the items (View:Filtered), checking that
	-- nothing moved (View:LayoutSig), filling the rows again (View:RefillSame), and the rest (the sections' values, the
	-- footer, the bag strip). Each is timed by a wrapper put on this window for the refills only, and taken off after.
	local split, wrapped = { list = 0, check = 0, fill = 0 }, {}
	local function unwrap() for _, w in ipairs(wrapped) do V[w[1]] = w[2] end; wrapped = {} end
	local function wrap(name, key)
		local real = V[name]
		if type(real) ~= "function" then return end
		wrapped[#wrapped + 1] = { name, rawget(V, name) }
		V[name] = function(self, ...)
			local t = clock()
			local a, b, c, d, e = real(self, ...)
			split[key] = split[key] + (clock() - t)
			return a, b, c, d, e
		end
	end
	local settleMs
	local fullPrice, fullAsked
	-- (2.6.0-beta5) the reading timed on its own: a scan ends by redrawing the windows (ITEMS_CHANGED), which "Reading" used
	-- to include, so it read as large as a drawing (Shweep's numbers: 11 ms, mostly that redraw)
	local realRefresh = ns.RefreshViews
	local ok, err = pcall(function()
		ns.RefreshViews = function() end
		local t = clock(); ns:Scan(); scanMs = clock() - t
		ns.RefreshViews = realRefresh
		for _ = 1, ns.PERF_DRAWS do
			local t1 = clock(); V:Refresh(true); local d = clock() - t1
			total, draws = total + d, draws + 1
			if d > peak then peak = d end
		end
		fullPrice, fullAsked = priceMs, asked   -- (the prices: the full drawings' only)
		-- and the redraw after a change where nothing moves (a stack growing): refilled in place. (2.6.0-beta6) Timed
		-- wherever the mouse is: over the bags they hold still instead (1.5.0), so the probe said "not used for this
		-- view" to anyone whose mouse rested there (Shweep's Classic Icons run). The window is told the mouse is away
		-- for these redraws only.
		mouseFrame, mouseHad = V.frame, rawget(V.frame, "IsMouseOver")
		mouseFrame.IsMouseOver = function() return false end
		wrap("Filtered", "list"); wrap("LayoutSig", "check"); wrap("RefillSame", "fill")
		local before = V.inPlaceRefills or 0
		for _ = 1, ns.PERF_DRAWS do
			local t1 = clock(); V:Refresh(nil, "items"); light = light + (clock() - t1)
		end
		lightN = (V.inPlaceRefills or 0) - before
		lightWhy = V.refillWhy
		mouseFrame.IsMouseOver = mouseHad; mouseFrame = nil
		-- and what follows any redraw: the item borders settling, every visible one measured again on each of the next
		-- few frames (Core/Buttons.lua, the border driver); one frame's worth timed here
		local B = ns.Buttons
		if B and B.BorderDriverRunning and B.BorderDriverRunning() and B.RealignModernBorders then
			local t1 = clock(); B:RealignModernBorders(); settleMs = clock() - t1
		end
	end)
	ns.RefreshViews = realRefresh
	if mouseFrame then mouseFrame.IsMouseOver = mouseHad end   -- (had it stopped part way)
	unwrap()   -- (the split's timers, off the window before it is drawn again below)
	if AH then AH.Price, AH.PriceFrom = realPrice, realFrom end
	-- every window drawn again from what was just read (the reading above redrew none of them)
	pcall(ns.RefreshViews, ns, true)
	if not ok then ns:Print("/bs perf stopped: %s", tostring(err)); return end
	local bankN = ns.atBank and #(ns.bankItems or {}) or 0
	ns:Print("Reading your bags: %.1f ms (%d items%s).", scanMs, #(ns.items or {}), bankN > 0 and (", and %d in your bank"):format(bankN) or "")
	ns:Print("Drawing your bags window in full: %.1f ms on average, %.1f ms at most (%d times).", total / draws, peak, draws)
	if lightN > 0 then
		ns:Print("Redrawing it when nothing moves (a stack growing): %.1f ms on average (%d times).", light / lightN, lightN)
		-- (2.6.0-beta6) and where that time goes
		local rest = math.max(0, light - split.list - split.check - split.fill)
		ns:Print("  Of that: %.1f ms listing your items, %.1f ms checking that nothing moved, %.1f ms updating %d item buttons, %.1f ms on the rest.",
			split.list / lightN, split.check / lightN, split.fill / lightN, V.laid and #V.laid or 0, rest / lightN)
	elseif lightWhy == "cached" then
		ns:Print("Redrawing it when nothing moves: not used for another character's bags.")
	elseif lightWhy == "gearsets" then
		ns:Print("Redrawing it when nothing moves: not used on the 'Gear Sets' tab.")
	elseif lightWhy == "colsort" then
		ns:Print("Redrawing it when nothing moves: not used while your bags are sorted by a column.")
	elseif lightWhy == "cleaning" then
		-- (2.6.0-beta7, Shweep's Modern run on beta6, within six seconds of a Clean Up: "not used this time (Clean Up is
		-- running). If /bs perf says so again, please report it") nothing to report: the bags lay out in full on purpose
		-- while a Clean Up runs (ns.CLEANUP_SECONDS), so it is said as the passing thing it is
		ns:Print("Redrawing it when nothing moves: not timed while Clean Up is running. Type /bs perf again in a few seconds.")
	else
		-- (2.6.0-beta6) anything else is worth hearing about: the reason in plain words
		local View = ns.View
		ns:Print("Redrawing it when nothing moves: not used this time (%s). If /bs perf says so again, please report it.",
			tostring(View and View.REFILL_WHY and View.REFILL_WHY[lightWhy] or lightWhy))
	end
	if settleMs then
		ns:Print("After any redraw, the item borders settle: %.1f ms on each of the next %d frames.", settleMs, (ns.Buttons and ns.Buttons.LAYOUT_SETTLE) or 4)
	end
	local source = AH and AH.SourceName and AH:SourceName()
	priceMs, asked = fullPrice or priceMs, fullAsked or asked
	if asked > 0 then
		ns:Print("Auction prices from %s: %.1f ms of each drawing, %d items asked each time.", source or "your price addon", priceMs / draws, math.floor(asked / draws + 0.5))
	else
		ns:Print("Auction prices: none asked%s.", source and "" or " (no price addon in use)")
	end
end

-- /bs cpu [seconds]: BagSmith's time per frame, by the game's addon profiler (average and peak, in milliseconds).
ns.CPU_SECONDS = 5
function ns:CpuProbe(seconds)
	local profiler = rawget(_G, "C_AddOnProfiler")
	local metric = Enum and Enum.AddOnProfilerMetric and Enum.AddOnProfilerMetric.LastTime
	if not (profiler and type(profiler.GetAddOnMetric) == "function" and metric) then
		-- (2.3.0-beta1, the plain-words pass, batch 11 #1)
		ns:Print("This version of the game doesn't report addon CPU time, so /bs cpu can't measure it.")
		return
	end
	-- (2.3.0-beta1, the plain-words pass, batch 11 #2)
	if ns.cpuRun then ns:Print("Already measuring. The result comes in a moment."); return end
	seconds = math.max(1, math.min(30, seconds or ns.CPU_SECONDS))
	local f = ns.cpuFrame or CreateFrame("Frame")
	ns.cpuFrame = f
	local run = { frames = 0, total = 0, peak = 0, left = seconds }
	ns.cpuRun = run
	ns:Print("Measuring BagSmith for %d seconds: scroll your bags, open windows or loot now.", seconds)
	f:SetScript("OnUpdate", function(_, elapsed)
		local ok, v = pcall(profiler.GetAddOnMetric, ADDON, metric)
		if ok and type(v) == "number" then
			run.frames = run.frames + 1
			run.total = run.total + v
			if v > run.peak then run.peak = v end
		end
		run.left = run.left - (elapsed or 0)
		if run.left <= 0 then
			f:SetScript("OnUpdate", nil)
			ns.cpuRun = nil
			if run.frames == 0 then ns:Print("The game gave no CPU numbers for BagSmith."); return end
			ns:Print("BagSmith used %.2f ms per frame on average, %.2f ms at most, over %d frames.", run.total / run.frames, run.peak, run.frames)
		end
	end)
end

SlashCmdList.BAGSMITH = function(msg)
	-- (2.0.0-beta17) part of BagSmith was not read (Core/Init.lua's load check): said again, then the command as asked
	if ns.LoadCheck and ns.LoadCheck:Incomplete() then ns.LoadCheck:Say() end
	local cmd, arg = (msg or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()
	if cmd == "" then cmd = "toggle" end
	local fn = commands[cmd]
	if fn then fn(arg); return end
	-- plugin commands (registered through BagSmith.API); "gamepad" is the Gamepad companion's, kept as the
	-- name the diagnostics used, and answered with a plain message when the companion is absent
	if ns.API and ns.API:DispatchCommand(cmd, arg) then return end
	-- (2.3.0-beta1, the plain-words pass, batch 11 #3 and audit #19)
	-- (2.5.0-beta1) the companion is retired: controller support is built in
	if cmd == "gamepad" then ns:Print(L["Gamepad support is built into BagSmith now. Turn on the game's Controller UI, and your bags work with your gamepad."]); return end
	commands.help()
end
