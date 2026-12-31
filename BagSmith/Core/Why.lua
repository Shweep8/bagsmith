local _, ns = ...
local L = ns.L
--[[ Why an item was left out (1.3.0).

	One vocabulary for every place BagSmith quietly keeps items out of something: the Disenchant Helper's
	list, the Loot Helper's suggestions, junk marking and selling. A place collects the items it held back
	under reason codes; this file turns them into the same words everywhere: a count line, the info
	tooltip's grouped lines, and the phrase on an empty card.
]]
local Why = {}
ns.Why = Why

Why.LABEL = {
	favorite = L["Favorites"],
	gearset = L["In a gear set"],
	bagKeeps = L["In a bag that ignores Sell Junk"],   -- (2.0.0-beta12) the game's "Ignore this bag: Sell Junk", set for its bag
	bagUnread = L["In a bag whose Sell Junk setting couldn't be read"],   -- (2.0.0-beta23) the beta22 audit's BS20-02
	-- (2.0.0-beta24) asked to ignore Sell Junk, and the game hasn't answered yet (Core/Junk.lua, J:Unanswered)
	bagWaiting = L["In a bag still being set to ignore Sell Junk"],
	-- (2.0.0-beta25) an automatic sale, and a kind of bag whose Sell Junk requests BagSmith can't see (Core/Junk.lua)
	bagUnwatched = L["In a bag whose Sell Junk changes BagSmith can't see"],
	junk = L["Marked as junk"],   -- (1.10.0-beta3) the Disenchant Helper leaves these for the vendor
	quest = L["Quest items"],
	pawn = function()   -- (2.2.0-beta1) the one upgrade addon that is on, by name; "Gear upgrades" with several
		local name = ns.Pawn and ns.Pawn.HoldName and ns.Pawn:HoldName()
		return name and L["%s upgrades"]:format(name) or L["Gear upgrades"]
	end,
	itemtree = L["ItemTree says to keep"],   -- (1.10.0-beta7) the optional ItemTree addon's Keep mark
	novalue = L["No vendor price"],
	refundable = L["Refundable"],
	tradeable = L["Still tradeable"],
	epic = L["Epics (off in settings)"],
	skill = L["Needs more Enchanting skill"],
	deExcluded = L["On your DE Exclusion List"],
	lootExcluded = L["On your Loot Exclusion List"],
	protected = L["Protected by you"],   -- (1.7.0-beta1) the Loot Helper's Protect
	questneed = L["Needed for a quest"],   -- (1.7.0-beta3) a quest objective asks for it
	unknown = L["Couldn't be checked right now"],
	-- (1.10.0-beta14, Shweep: "agreed") ItemTree is on for this Helper and hasn't answered about these yet
	itemtreewait = L["Waiting for ItemTree"],
}
-- how many, for the empty card's sentence: the English for one and for more (ns.LN picks the language's own)
local M = ns.Mark
Why.NOUN = {
	favorite = { M"%d favorite", M"%d favorites" },
	gearset = { M"%d item in a gear set", M"%d items in a gear set" },
	bagKeeps = { M"%d item in a bag that ignores Sell Junk", M"%d items in bags that ignore Sell Junk" },
	bagUnread = { M"%d item in a bag whose Sell Junk setting couldn't be read", M"%d items in bags whose Sell Junk setting couldn't be read" },
	bagWaiting = { M"%d item in a bag still being set to ignore Sell Junk", M"%d items in bags still being set to ignore Sell Junk" },
	bagUnwatched = { M"%d item in a bag whose Sell Junk changes BagSmith can't see", M"%d items in bags whose Sell Junk changes BagSmith can't see" },
	junk = { M"%d item you marked as junk", M"%d items you marked as junk" },
	quest = { M"%d quest item", M"%d quest items" },
	pawn = { M"%d gear upgrade", M"%d gear upgrades" },   -- (the one upgrade addon that is on, by name: Why:Count)
	itemtree = { M"%d item ItemTree says to keep", M"%d items ItemTree says to keep" },
	novalue = { M"%d item with no vendor price", M"%d items with no vendor price" },
	refundable = { M"%d refundable item", M"%d refundable items" },
	tradeable = { M"%d still-tradeable item", M"%d still-tradeable items" },
	epic = { M"%d epic", M"%d epics" },
	skill = { M"%d item above your Enchanting skill", M"%d items above your Enchanting skill" },
	deExcluded = { M"%d item on your DE Exclusion List", M"%d items on your DE Exclusion List" },
	lootExcluded = { M"%d item on your Loot Exclusion List", M"%d items on your Loot Exclusion List" },
	protected = { M"%d item you protected", M"%d items you protected" },
	questneed = { M"%d item a quest needs", M"%d items quests need" },
	unknown = { M"%d item that couldn't be checked", M"%d items that couldn't be checked" },
	itemtreewait = { M"%d item waiting for ItemTree", M"%d items waiting for ItemTree" },
}
function Why:Count(code, n)
	local noun = self.NOUN[code]
	if not noun then return ("%d %s"):format(n, code) end
	local name = code == "pawn" and ns.Pawn and ns.Pawn.HoldName and ns.Pawn:HoldName()   -- (2.2.0-beta1)
	if name then return ns.LN("%d %s upgrade", "%d %s upgrades", n):format(n, name) end
	return ns.LN(noun[1], noun[2], n):format(n)
end
Why.ORDER = { "favorite", "protected", "gearset", "bagKeeps", "bagWaiting", "bagUnread", "bagUnwatched", "junk", "quest", "questneed", "pawn", "itemtree", "itemtreewait", "deExcluded", "lootExcluded", "refundable", "tradeable", "epic", "skill", "novalue", "unknown" }
Why.SHOWN_NAMES = 3

-- (2.2.0-beta1) a label can be a function, for words that follow a setting (the upgrade addons' names)
local function word(v) if type(v) == "function" then local ok, w = pcall(v); return ok and w or nil end return v end
Why.Word = word
function Why:New() return { total = 0, by = {} } end
function Why:Add(h, code, name)
	if not (h and code) then return end
	h.by[code] = h.by[code] or {}
	table.insert(h.by[code], name or "?")
	h.total = h.total + 1
end
-- One tooltip line per reason, in a fixed order: "Favorites (2): Tear of Grief, Heavy Linen Gloves".
function Why:Lines(h)
	local out = {}
	if not h then return out end
	for _, code in ipairs(self.ORDER) do
		local names = h.by[code]
		if names and #names > 0 then
			local shown = {}
			for i = 1, math.min(#names, self.SHOWN_NAMES) do shown[i] = names[i] end
			local more = #names - #shown
			local list = table.concat(shown, ", ")
			if more > 0 then list = L["%s, and %d more"]:format(list, more) end
			out[#out + 1] = ("|cffe6b450%s (%d):|r %s"):format(word(self.LABEL[code]) or code, #names, list)
		end
	end
	return out
end
function Why:Line(code, names)
	local h = self:New()
	for _, n in ipairs(names or {}) do self:Add(h, code, n) end
	return self:Lines(h)[1]
end
-- "2 favorites, 1 item in a gear set and 1 quest item"
function Why:Phrase(h)
	local parts = {}
	if not h then return "" end
	for _, code in ipairs(self.ORDER) do
		local names = h.by[code]
		if names and #names > 0 then
			parts[#parts + 1] = self:Count(code, #names)
		end
	end
	return ns.AndList(parts)
end

-- The small info icon: hover for the grouped reasons (button.title and button.lines).
function Why.InfoButton(parent)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(14, 14)
	b.tex = b:CreateTexture(nil, "ARTWORK"); b.tex:SetAllPoints(); b.tex:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-info.tga")
	b:SetScript("OnEnter", function(self)
		if not (self.lines and ns.TooltipsOK and ns.TooltipsOK()) then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		ns.TipText(GameTooltip, self.title or "", 1, 1, 1)
		for _, l in ipairs(self.lines) do ns.TipLine(GameTooltip, l, 0.9, 0.9, 0.9, true) end
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", function() GameTooltip:Hide() end)
	return b
end
