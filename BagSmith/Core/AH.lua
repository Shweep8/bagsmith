--[[
	BagSmith - Core/AH.lua

	Auction house prices, for the optional "AH Price" column and the Loot and
	Disenchant Helpers, from Auctionator or (1.6.0) Blackthornes Tradeskills or
	(2.0.0-beta31) TradeSkillMaster, each through its own public interface (see
	SOURCES below), and from any addon that registers a price source through
	BagSmith.API 1.3 (AH:AddSource, below). Prices are per item, in copper; nil
	when the source has none. None of the three offers a public "scan
	finished" notice, so the column refreshes when the auction house closes and
	on BagSmith's own refreshes; a registered source can say its prices changed.
--]]
local ADDON, ns = ...
local L = ns.L
local AH = {}
ns.AH = AH

local CALLER = "BagSmith"

-- (1.6.0) Price sources. Each is read only through its own public, supported interface, at the moment of use, so load
-- order never matters and a missing or misbehaving source just means "no price":
--   auctionator   Auctionator.API.v1 (Auctionator 340's own files); every call takes a caller ID and raises on bad
--                 arguments, so each is wrapped. Age is in days.
--   blackthornes  BlackthornesTS_API (Blackthornes Tradeskills' Logic/PublicAPI.lua, version 1, which its author made
--                 for other addons): GetPrice(item) in copper, GetPriceAge(item) in seconds since your own scan saw it;
--                 neither raises, but each call is wrapped all the same. Its price is its market value (your scans, then
--                 guild prices, then other price addons filling gaps); a price from those has no age.
-- Price Source (ns.db.priceSource): "auto" uses the first installed in ORDER (Auctionator first, so nobody's numbers
-- change on update); a chosen source that isn't installed falls back to the other rather than giving no prices.
local function auctionatorApi()
	local a = type(Auctionator) == "table" and type(Auctionator.API) == "table" and Auctionator.API.v1
	return type(a) == "table" and a or nil
end
local function aCall(name, ...)
	local a = auctionatorApi()
	local fn = a and a[name]
	if type(fn) ~= "function" then return nil end
	local ok, v = pcall(fn, CALLER, ...)
	if ok then return v end
	return nil
end
local function btsApi()
	local a = type(BlackthornesTS_API) == "table" and BlackthornesTS_API or nil
	if a and (tonumber(a.version) or 0) >= 1 and type(a.GetPrice) == "function" then return a end
	return nil
end
local function bCall(name, item)
	local a = btsApi()
	local fn = a and a[name]
	if type(fn) ~= "function" or item == nil then return nil end
	local ok, v = pcall(fn, item)
	if ok and type(v) == "number" and v == v then return v end
	return nil
end
-- (1.6.0-beta6, the beta5 audit's advisory) a usable price is a real, finite amount above zero: not a string, not zero or
-- below, not NaN, not infinity. Both sources go through it.
local function positive(v) return type(v) == "number" and v == v and v > 0 and v < math.huge and v or nil end
local MAX_AGE_DAYS = 21

local SOURCES = {
	auctionator = {
		name = "Auctionator",
		available = function() local a = auctionatorApi(); return a ~= nil and type(a.GetAuctionPriceByItemLink) == "function" end,
		price = function(rec)
			local v
			if rec.link then v = aCall("GetAuctionPriceByItemLink", rec.link) end
			if v == nil and rec.itemID then v = aCall("GetAuctionPriceByItemID", rec.itemID) end
			return positive(v)
		end,
		-- days, or nil and why: "unknown" (no date for this price)
		age = function(rec)
			local v
			if rec.link then v = aCall("GetAuctionAgeByItemLink", rec.link) end
			if v == nil and rec.itemID then v = aCall("GetAuctionAgeByItemID", rec.itemID) end
			if type(v) == "number" and v == v and v >= 0 and v < math.huge then return v end
			return nil, "unknown"
		end,
		noPrice = L["Auctionator has no price for %s yet. Open the Auction House and run an Auctionator scan, or search for it there, and BagSmith will pick the price up."],
		column = L["Prices from Auctionator's last auction house scan."],
	},
	blackthornes = {
		name = "Blackthornes Tradeskills",
		available = function() return btsApi() ~= nil end,
		price = function(rec)
			local v = positive(bCall("GetPrice", rec.link))
			if v == nil and rec.itemID then v = positive(bCall("GetPrice", rec.itemID)) end
			return v
		end,
		age = function(rec)
			local s = bCall("GetPriceAge", rec.link)
			if s == nil and rec.itemID then s = bCall("GetPriceAge", rec.itemID) end
			-- (1.6.0-beta6, the beta5 audit's F5) no age of your own (guild data, another addon) is "unknown", not old
			if type(s) ~= "number" or s < 0 or s ~= s or s == math.huge then return nil, "unknown" end
			local days = math.floor(s / 86400)
			if days > MAX_AGE_DAYS then return nil, "old" end
			return days
		end,
		noPrice = L["Blackthornes Tradeskills has no price for %s yet. Open the Auction House and scan (/bts scan), and BagSmith will pick the price up."],
		column = L["Prices from Blackthornes Tradeskills' auction house scans."],
	},
}
AH.ORDER = { "auctionator", "blackthornes" }
AH.SOURCES = SOURCES
-- (2.3.0-beta1, the plain-words pass, batch 1 #9 and audit #4)
AH.INSTALL_HINT = L["Shows auction house prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use this column."]

------------------------------------------------------------------------
-- (2.0.0-beta31, the 2.1.0 list, Shweep: "our API / Plugin support, does it allow for any AH addon author to build a
-- plugin so their data can be added to BagSmith"; "yes to above") More sources: one door, AH:AddSource, which BagSmith
-- uses itself for TradeSkillMaster and BagSmith.API 1.3's RegisterPriceSource opens to other addons. A source added
-- this way comes after those before it, in Price Source's list and on Automatic. Its answers go through the same test
-- as every source's (a real amount above zero); its function runs protected, and after MAX_FAILS errors it is switched
-- off until the next reload, said once in chat. Its words in the game are ours, naming it, never its own text.
--   def: name (as players see it), price(details) -> copper[, days] (details: { itemLink, itemID }), available()
--   (optional: whether it can answer now), from (optional: the tooltip's second line when a price has no date; "From
--   <name>" without one), noPrice and column (optional: ours, naming it, without them).
------------------------------------------------------------------------
AH.MAX_FAILS = 5
AH.MAX_ADDED = 8   -- sources from other addons, in all
local addedCount = 0
-- a name in our own sentences: plain, short, with no %% or markup to trip them
local function plainName(s) return ((tostring(s or ""):gsub("[%c|]", " "):gsub("%%", "")):match("^%s*(.-)%s*$")):sub(1, 40) end
-- (2.0.0-beta33, the beta32 audit's BS32-01) A source switched off by its fifth error stops answering at once (it
-- "fails"), but is switched off only at the end of that frame: then the helpers are told (CheckSource) and the bags
-- and bank redraw from the next source. Until then it is still the source in use, answering nothing, so a pass over
-- prices (a sort, a section's total, a helper's repaint, a tooltip) never mixes two sources: the items it asks after
-- the error read as having no price, and the redraw a frame later prices them from the next source. (In beta31 and
-- beta32 it was switched off on the spot, and a sort by AH Price went on with the next source part way through; and
-- nothing redrew the bags.)
local function switchOff(d)
	if d.off then return end
	d.off = true
	-- said once: d.off is set here only, and an id can't be registered twice
	-- (2.3.0-beta1, the plain-words pass, batch 2 #12)
	if ns.Print then ns:Print(L["%s kept failing to give prices, so BagSmith won't ask it again until you reload."], d.name) end
	if AH:CheckSource() and ns.ready then ns:RefreshViews(true) end
end
-- a price's age as the tooltip reads it: whole days, or "old" (past the cutoff), or "unknown" (none given, or not a
-- number of days)
local function ageOf(days)
	if type(days) ~= "number" or days ~= days or days < 0 or days == math.huge then return nil, "unknown" end
	if days > MAX_AGE_DAYS then return nil, "old" end
	return math.floor(days)
end
function AH:AddSource(key, def)
	local d = { name = plainName(def.name), fails = 0, addon = def.addon }
	local ask = def.price
	local function call(rec)
		if d.off or d.failing then return nil end
		local details = { itemLink = rec.link, itemID = rec.itemID or (rec.link and tonumber(tostring(rec.link):match("item:(%d+)"))) }
		local ok, copper, days = pcall(ask, details)
		if not ok then
			d.fails = d.fails + 1
			if d.fails >= AH.MAX_FAILS and not d.failing then
				d.failing = true
				if C_Timer and C_Timer.After then C_Timer.After(0, function() switchOff(d) end) else switchOff(d) end
			end
			return nil
		end
		return positive(copper), days
	end
	d.available = function()
		if d.off or d.joining then return false end
		if def.available then local ok, v = pcall(def.available); return ok and v and true or false end
		return true
	end
	d.price = function(rec) return (call(rec)) end
	d.age = function(rec)
		local copper, days = call(rec)
		if not copper then return nil, "unknown" end
		return ageOf(days)
	end
	-- (2.0.0-beta33, the beta32 audit's BS32-03) price and age from one call: its callback answers both at once
	d.quote = function(rec)
		local copper, days = call(rec)
		if not copper then return nil end
		local a, why = ageOf(days)
		return copper, a or why
	end
	d.from = def.from or function() return L["From %s"]:format(d.name) end
	d.noPrice = def.noPrice or L["%s has no price for %s yet."]:format((d.name:gsub("%%", "")), "%s")
	d.column = def.column or L["Prices from %s."]:format(d.name)
	SOURCES[key] = d
	self.ORDER[#self.ORDER + 1] = key
	-- (2.0.0-beta34, the beta33 re-audit's BS33-01) A source added once BagSmith is ready (from another source's
	-- callback, or an addon loading late) joins at the end of that frame, as a failing one leaves: until then it isn't
	-- offered (not listed, not used, not in use), then the settings signal redraws the windows and Settings once, and
	-- its handler here (AH:CheckSource, below) tells the helpers if the source in use changed. So inside a frame the
	-- source in use changes only by the player's own pick, and nothing redraws inside a redraw. (In beta31 to beta33 it
	-- was switched to at once, part way through whatever pass asked, and the signal redrew the open window inside the
	-- redraw that asked.) A source added while BagSmith loads, as most are, is offered at once, as before.
	if ns.ready then
		d.joining = true
		local function join()
			d.joining = nil
			ns:Fire("SETTINGS_CHANGED", "cols")
		end
		if C_Timer and C_Timer.After then C_Timer.After(0, join) else join() end
	end
	return d
end

-- TradeSkillMaster, through its public TSM_API (App/API.lua, documented for other addons; read for behaviour only,
-- its own code is All Rights Reserved): ToItemString(link) gives its item string, and GetCustomPriceValue(key,
-- itemString) copper per item, or nil and a message. Both raise on a bad argument, so each call is wrapped (as
-- AH:AddSource wraps every source). "i:<itemID>" is a valid item string, for an item known only by its number. Its
-- prices come from the TSM Desktop App and have no date in the public API: the tooltip names the price instead.
-- Which price: ns.db.tsmPrice, "TSM Price" in Settings while TradeSkillMaster is the source in use.
AH.TSM_PRICES = { { key = "DBMarket", label = L["Market Value"] }, { key = "DBMinBuyout", label = L["Minimum Buyout"] }, { key = "DBRegionMarketAvg", label = L["Region Market Average"] } }
local function tsmApi()
	local a = type(TSM_API) == "table" and TSM_API or nil
	return (a and type(a.ToItemString) == "function" and type(a.GetCustomPriceValue) == "function") and a or nil
end
function AH.TSMPriceLabel()
	local want = ns.db and ns.db.tsmPrice or "DBMarket"
	for _, o in ipairs(AH.TSM_PRICES) do if o.key == want then return o.label end end
	return AH.TSM_PRICES[1].label
end
AH:AddSource("tsm", {
	name = "TradeSkillMaster",
	available = function() return tsmApi() ~= nil end,
	price = function(details)
		local a = tsmApi()
		if not a then return nil end
		local s
		if details.itemLink then local ok, v = pcall(a.ToItemString, details.itemLink); if ok and type(v) == "string" then s = v end end
		if not s and details.itemID then s = "i:" .. math.floor(details.itemID) end
		if not s then return nil end
		local key = ns.db and ns.db.tsmPrice or "DBMarket"
		local ok, v = pcall(a.GetCustomPriceValue, key, s)
		if ok then return v end
		return nil
	end,
	from = function() return ("From TradeSkillMaster (%s)"):format(AH.TSMPriceLabel()) end,
	noPrice = L["TradeSkillMaster has no price for %s yet. Its prices come from the TSM Desktop App."],
	column = L["Prices from TradeSkillMaster."],
})

-- The source in use ("auctionator" or "blackthornes"), or nil when neither is installed.
function AH:Source()
	local want = ns.db and ns.db.priceSource or "auto"
	if want ~= "auto" and SOURCES[want] and SOURCES[want].available() then return want end
	for _, key in ipairs(self.ORDER) do if SOURCES[key].available() then return key end end
	return nil
end
function AH:SourceName() local k = self:Source(); return k and SOURCES[k].name or nil end
function AH:Installed(key) return SOURCES[key] ~= nil and SOURCES[key].available() end
-- "Prices from ...", for the AH column's tips, or the install hint.
function AH:ColumnText() local k = self:Source(); return k and SOURCES[k].column or self.INSTALL_HINT end
-- The source's own "no price yet" hint, naming the item.
function AH:NoPriceText(what)
	local k = self:Source()
	if not k then return self.INSTALL_HINT end
	return SOURCES[k].noPrice:format(what or L["this item"])
end

-- True when a price source is installed and offers its price lookup.
function AH:Available() return self:Source() ~= nil end

-- Price per item from the source in use, or nil.
function AH:Price(rec)
	local k = rec and self:Source()
	if not k then return nil end
	return SOURCES[k].price(rec)
end
-- (2.0.0-beta34, the beta33 re-audit's BS33-01) The price per item from one named source, or nil: a sort by AH Price
-- keeps the source it started with for every item it asks about (ns:CurrentSorter).
function AH:PriceFrom(k, rec)
	local src = k and rec and SOURCES[k]
	if not src then return nil end
	return src.price(rec)
end

-- (1.6.0-beta11, Shweep: "handle everywhere") A soulbound item can't be sold at the auction house, so it has no AH
-- value anywhere: not in the AH Price column, the section totals, sorting by AH price, item tooltips, the Loot Helper
-- or the Disenchant Helper. Every bind-on-pickup item in your bags is soulbound, and so is anything bound once used.
-- AH:Price stays the item's market price (the Disenchant Helper's materials, which can be sold, use it).
function AH:Sellable(rec) return not (rec and rec.isBound) end

-- (2.3.0-beta1, the maintainer's pick A: AH on section headers) One redraw, one look at each item's price. Every
-- section header shows its AH total now, whether or not the window has the AH Price column, so every price-addon user
-- pays for the totals on every redraw; Auctionator, Blackthornes Tradeskills and TradeSkillMaster are asked once per
-- item each time. So a redraw (one View:Refresh) keeps a memo: the first ask for an item, from the headers, the column,
-- the Total row or a sort by AH Price, goes to the price addon, and the rest of that redraw reads the answer (no price
-- too). The memo is the redraw's own: View:Refresh starts a fresh one (AH:BeginPass) and drops it when it ends
-- (AH:EndPass), so a price is never served from an earlier redraw (prices change when a scan finishes). Outside a
-- redraw nothing is remembered: the helpers and the item tooltip ask as they always have (AH:Price and AH:Quote, which
-- don't come through here; only the windows' drawing does). A redraw that fails part way can't drop its memo, but the
-- next redraw starts its own. Kept by source and by the item's link, or its number without one, the key the sources
-- ask by.
local pass   -- the redraw in progress: pass[source][link or itemID] = price per item, or false for none
function AH:BeginPass()
	local m = {}
	pass = m
	return m
end
-- (a redraw inside another starts its own memo; when it ends, the outer one goes on without one: never a mix)
function AH:EndPass(m) if pass == m then pass = nil end end
local function inUse(self, _, rec) return self:Price(rec) end
local function from(self, k, rec) return self:PriceFrom(k, rec) end
local function passPrice(self, k, rec, ask)
	local key = pass and k and rec and (rec.link or rec.itemID)
	if key == nil then return ask(self, k, rec) end
	local seen = pass[k]
	if not seen then seen = {}; pass[k] = seen end
	local p = seen[key]
	if p == nil then p = ask(self, k, rec) or false; seen[key] = p end
	return p or nil
end

-- The stack's value (price x count), or nil. Nil for a soulbound item (1.6.0-beta11).
function AH:StackValue(rec)
	if not self:Sellable(rec) then return nil end
	local p = passPrice(self, pass and self:Source(), rec, inUse)
	return p and p * (rec.count or 1) or nil
end
-- (2.0.0-beta34) the same, from one named source
function AH:StackValueFrom(k, rec)
	if not self:Sellable(rec) then return nil end
	local p = passPrice(self, k, rec, from)
	return p and p * (rec.count or 1) or nil
end

-- Days since the source last saw the item, or nil (over 21 days, or never, or a price with no scan of your own).
function AH:Age(rec)
	local k = rec and self:Source()
	if not k then return nil end
	return (SOURCES[k].age(rec))
end
-- (1.6.0-beta6, F5) The same, telling the two nils apart: days, or "old" (older than the cutoff), or "unknown" (no date
-- for this price: guild data, another addon, or a source that gave none).
function AH:AgeInfo(rec)
	local k = rec and self:Source()
	if not k then return "unknown" end
	local days, why = SOURCES[k].age(rec)
	if days then return days end
	return why == "old" and "old" or "unknown"
end

-- (2.0.0-beta33, the beta32 audit's BS32-03) One quote: the price per item, how old it is (whole days, "old" or
-- "unknown") and the source it came from, from one look at one source: a source added through AH:AddSource answers
-- both in one call; Auctionator and Blackthornes Tradeskills are asked for each, of the same source. Should the source
-- in use be another once it has answered (a source's own call could change the setting), the quote is asked again,
-- once, of the one in use; a source's name never goes with another's price. Nil when there is no price.
function AH:Quote(rec)
	for _ = 1, 2 do
		local k = rec and self:Source()
		if not k then return nil end
		local src = SOURCES[k]
		local p, age
		if src.quote then
			p, age = src.quote(rec)
		else
			p = src.price(rec)
			if p then local days, why = src.age(rec); age = days or (why == "old" and "old" or "unknown") end
		end
		if self:Source() == k then
			if not p then return nil end
			return p, age or "unknown", k
		end
	end
	return nil
end

-- The column is shown in at least one window.
function AH:ColumnOn()
	if not self:Available() then return false end
	return ns.IndexOf(ns.db.cols, "ah") ~= nil or ns.IndexOf(ns.db.bankCols, "ah") ~= nil
end

-- Lines added to an item's tooltip while the column is on.
function AH:AddTooltipLines(tip, rec)
	-- (1.9.0-beta2, Shweep) its own setting, Show AH Price in Item Tooltips (it used to follow the AH Price column)
	if not (tip and rec and ns.db and ns.db.tipAHPrice and self:Available()) then return end
	if not self:Sellable(rec) then return end   -- (1.6.0-beta11) the game's tooltip already says Soulbound
	-- (2.0.0-beta33, the beta32 audit's BS32-03) the price, its age and the name under it from one quote (AH:Quote): in
	-- beta31 and beta32 the price and the age were two asks, and the name was the source in use after both, which could
	-- be another by then
	local p, age, k = self:Quote(rec)
	if not p then
		ns.TipLine(tip, L["AH Price: not scanned"], 0.6, 0.6, 0.6)
		return
	end
	tip:AddDoubleLine(L["AH Price (each)"], ns.Money(p), 0.98, 0.78, 0.46, 1, 1, 1)
	local when
	local from = SOURCES[k] and SOURCES[k].from
	-- (2.0.0-beta31, Shweep's "3. Yes") a source whose prices have no date names itself, and TradeSkillMaster its price
	if age == "unknown" and from then when = from()
	elseif age == "unknown" then when = L["Scan date unknown"]   -- (1.6.0-beta6, F5; Shweep's wording)
	elseif age == "old" then when = L["Over 3 weeks old"]
	elseif age < 1 then when = L["Seen today"]
	elseif age < 2 then when = L["Seen yesterday"]
	else when = L["Seen %d days ago"]:format(age) end
	ns.TipLine(tip, when, 0.6, 0.6, 0.6)
end

ns:On("AUCTION_HOUSE_CLOSED", function() if AH:ColumnOn() then ns:RefreshViews(true) end end)
-- A price addon may load after BagSmith: offer the column as soon as it does.
ns:On("ADDON_LOADED", function(name)
	if (name == "Auctionator" or name == "Blackthornes_TS" or name == "TradeSkillMaster") and ns.ready then ns:Fire("SETTINGS_CHANGED", "cols") end
end)
-- (1.6.0) a different source repaints everything that shows prices. (1.6.0-beta6, the beta5 audit's F1) Whenever the
-- source in use changes (Price Source, a profile switch, a price addon loading late), PRICE_SOURCE_CHANGED tells the
-- Loot and Disenchant Helpers, which repaint their values, order and recommendations from it.
function AH:CheckSource()
	local now = self:Source()
	if now == self.lastSource then return false end
	local was = self.lastSource
	self.lastSource = now
	if ns.ready then ns:Fire("PRICE_SOURCE_CHANGED", now, was) end
	return true
end
ns:OnSignal("ADDON_READY", function() AH.lastSource = AH:Source() end)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key == "priceSource" and ns.ready then ns:RefreshViews(true) end
	if key == nil or key == "priceSource" or key == "cols" then AH:CheckSource() end
	-- (2.0.0-beta31) another TradeSkillMaster price: everything that shows prices, and the helpers, from it
	if key == "tsmPrice" and ns.ready and AH:Source() == "tsm" then ns:RefreshViews(true); ns:Fire("PRICE_SOURCE_CHANGED", "tsm", "tsm") end
end)

------------------------------------------------------------------------
-- (2.0.0-beta31) BagSmith.API 1.3: price sources from other addons (docs/API.md). No plugin registration is needed.
--   RegisterPriceSource(name, id, getPrice) -> true, or false if refused (said once in chat)
--     name      as players see it in Settings > Addon Sources > Auction Price Source, the tooltip and the helpers'
--               hints (plain text, 40 characters at most)
--     id        letters, digits, _ - . (40 at most). Price Source saves it as "x:<id>".
--     getPrice(details) -> copper[, days]
--               details: { itemLink = the item's link or nil, itemID = its number or nil }
--               copper: the price of one, a number above zero; anything else is "no price". days: optional, how
--               old the price is (0 or more); without it the tooltip says where the price is from.
--   PricesChanged(id) -> true, or false for an id that isn't registered. Your prices changed: what shows prices
--     redraws (many calls in one frame make one redraw).
--   IsPriceSourceInUse(id) -> whether it is the source BagSmith takes prices from now.
-- Each function accepts a dot or a colon call.
------------------------------------------------------------------------
local refusedSaid = {}
local function refuse(id, why)
	local k = tostring(id) .. "|" .. why
	if not refusedSaid[k] and ns.Print then
		refusedSaid[k] = true
		ns:Print("An addon's price source (%s) couldn't be added: %s.", type(id) == "string" and id ~= "" and id or "no id", why)
	end
	return false
end
function AH:RegisterAddon(name, id, getPrice)
	if type(name) ~= "string" or plainName(name) == "" or type(id) ~= "string" or id == "" or #id > 40 or not id:match("^[%w_%-%.]+$")
		or type(getPrice) ~= "function" then
		return refuse(id, "it needs a name, an id (letters, digits, _ - .) and getPrice")
	end
	local key = "x:" .. id
	if SOURCES[key] then return refuse(id, ("%q is already registered"):format(id)) end
	if addedCount >= self.MAX_ADDED then return refuse(id, ("BagSmith takes %d price sources from other addons, and already has them"):format(self.MAX_ADDED)) end
	addedCount = addedCount + 1
	self:AddSource(key, { name = name, price = getPrice, addon = true })
	return true
end
-- (2.0.0-beta33, the beta32 audit's BS32-02) A frame's reports are kept, each source's, and the one refresh queued for
-- them, when it runs, redraws and tells the helpers once if the source in use then is one that reported: a source that
-- reported and was then left before the frame ended asks for nothing, and the one picked meanwhile that reported too is
-- not lost. (In beta31 and beta32 the queued refresh was the first reporter's: Alpha's report, a switch to Beta, then
-- Beta's own reports were swallowed, and an open Loot Helper question stayed open.)
local changeQueued, changed = false, {}
function AH:PricesChangedFor(id)
	local key = type(id) == "string" and ("x:" .. id) or nil
	local d = key and SOURCES[key]
	if not (d and d.addon) then return false end
	changed[key] = true
	if changeQueued then return true end
	changeQueued = true
	local function go()
		changeQueued = false
		local now = AH:Source()
		local hit = now ~= nil and changed[now]
		changed = {}
		if hit and ns.ready then ns:RefreshViews(true); ns:Fire("PRICE_SOURCE_CHANGED", now, now) end
	end
	if C_Timer and C_Timer.After then C_Timer.After(0, go) else go() end
	return true
end
function AH:InUse(id) return type(id) == "string" and self:Source() == ("x:" .. id) end
local API = _G.BagSmith and _G.BagSmith.API
local function args(first, ...) if first == API then return ... end return first, ... end
if API then
	API.RegisterPriceSource = function(...) return AH:RegisterAddon(args(...)) end
	API.PricesChanged = function(...) return AH:PricesChangedFor((args(...))) end
	API.IsPriceSourceInUse = function(...) return AH:InUse((args(...))) end
end
