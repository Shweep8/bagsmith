local ADDON, ns = ...
local L = ns.L
--[[
	Disenchant Helper (1.2.0).

	A window that lists the gear in your bags worth considering, with three
	values per item (vendor, AH, and what its disenchant materials should be
	worth) and a verdict, then walks you through it one item at a time: the
	item at the top is armed on a secure button, you click it (or press the
	keybinding), the cast happens, the loot window shows the materials, and
	the next item comes up. Skip passes on an item for the session; Never
	keeps an item out for good.

	What it knows and where from:
	- Results (which materials, how likely, how many) come from a table shipped
	  here, per quality, item-level bracket and armor-or-weapon, the game's own
	  tables. Every cast's actual loot is recorded locally per bracket, and once
	  a bracket has enough of your own results (CALIBRATE_AT), those take over
	  for that bracket; the window says which it is using.
	- (1.8.0) Materials the table doesn't list are learned by item ID from the cast's own loot window (DE:LearnMaterial),
	  and gear past the table's item levels learns from your own results alone (DE:FallbackKey).
	- Prices come from the price addon BagSmith already reads (Core/AH.lua: Auctionator or, 1.6.0, Blackthornes Tradeskills):
	  the item's own AH price on the "sell it" side, the materials' prices on the
	  "disenchant it" side. No price addon: dashes and the install note, and no
	  recommendation (vendor against vendor is rarely interesting). A material
	  with no price yet: a ? (2.7.3; it said "no price yet"), the item's tooltip naming it, with the scan hint.
	- Eligibility: bags only; weapons and armor; uncommon and rare, epics only by
	  setting; never favorites, gear-set pieces or items on the never list;
	  refundable and still-tradeable items skipped by setting; only what your
	  Enchanting skill can disenchant.

	Nothing is cast by this file: the cast is a secure action the player
	triggers. Attributes are set out of combat only, and a state driver blanks
	the button in combat.
]]
local DE = {}
ns.Disenchant = DE

DE.SPELL_ID = 13262            -- Disenchant
DE.CALIBRATE_AT = 20           -- your own results take over for a bracket from this many casts
DE.MIN_QUALITY = 2             -- uncommon
DE.W = 640
DE.MIN_W, DE.MIN_H = 620, 320   -- the six columns at their widths need 612 inside the window

-- Materials by item ID (the names come from the game when an item is known).
local M = {
	strangeDust = 10940, soulDust = 11083, visionDust = 11137, dreamDust = 11176, illusionDust = 16204,
	lesserMagic = 10938, greaterMagic = 10939, lesserAstral = 10998, greaterAstral = 11082,
	lesserMystic = 11134, greaterMystic = 11135, lesserNether = 11174, greaterNether = 11175,
	lesserEternal = 16202, greaterEternal = 16203,
	smallGlimmering = 10978, largeGlimmering = 11084, smallGlowing = 11138, largeGlowing = 11139,
	smallRadiant = 11177, largeRadiant = 11178, smallBrilliant = 14343, largeBrilliant = 14344,
	nexusCrystal = 20725,
}
DE.MATS = M
-- (1.7.3-beta5) Each material's quality, for its rarity color before the game has the item loaded: dust is common,
-- essences uncommon, shards rare, the Nexus Crystal epic.
DE.MAT_QUALITY = {}
for key, id in pairs(M) do
	DE.MAT_QUALITY[id] = key:find("Dust$") and 1 or (key:find("Magic$") or key:find("Astral$") or key:find("Mystic$")
		or key:find("Nether$") or key:find("Eternal$")) and 2 or key == "nexusCrystal" and 4 or 3
end

-- Uncommon brackets: dust (min, max), essence (min, max), shard. Armor favors dust, weapons favor essence.
-- Chances: the favored one 75%, the other 20%, the shard 5%, where DE.UNCOMMON_CHANCES has no others.
-- (2.7.5, Shweep, with two public tables for Forever: "I want to make sure we are improving our table for all levels
-- not just what we've already seen") Every row checked against them, and against the results there are. The essences
-- from item level 26 to 60 were one step too low, since 1.5.0. weapon = the essence of the bracket's weapons where
-- it isn't the armor's: item level 21 to 30 gives weapons Greater Magic (a weapon of Shweep's at 21 to 25 and
-- another player's at 26 to 30 did, and Classic players have reported the same). From 61 up, two or three Greater
-- Eternal.
DE.UNCOMMON = {
	{ 5, 15, M.strangeDust, 1, 2, M.lesserMagic, 1, 2, M.smallGlimmering },
	{ 16, 20, M.strangeDust, 2, 3, M.greaterMagic, 1, 2, M.smallGlimmering },
	{ 21, 25, M.strangeDust, 4, 6, M.lesserAstral, 1, 2, M.smallGlimmering, weapon = M.greaterMagic },   -- (Lesser Astral since 2.3.0-beta8, below)
	{ 26, 30, M.soulDust, 1, 2, M.greaterAstral, 1, 2, M.largeGlimmering, weapon = M.greaterMagic },
	{ 31, 35, M.soulDust, 2, 5, M.lesserMystic, 1, 2, M.smallGlowing },
	{ 36, 40, M.visionDust, 1, 2, M.greaterMystic, 1, 2, M.largeGlowing },
	{ 41, 45, M.visionDust, 2, 5, M.lesserNether, 1, 2, M.smallRadiant },
	{ 46, 50, M.dreamDust, 1, 2, M.greaterNether, 1, 2, M.largeRadiant },
	{ 51, 55, M.dreamDust, 2, 5, M.lesserEternal, 1, 2, M.smallBrilliant },
	{ 56, 60, M.illusionDust, 1, 2, M.greaterEternal, 1, 2, M.largeBrilliant },
	{ 61, 99, M.illusionDust, 2, 5, M.greaterEternal, 2, 3, M.largeBrilliant },
}
-- (1.9.0-beta1) Item level 5 to 15 on Forever, from a player's 60 disenchants of green armor: Strange Dust 63%, Lesser
-- Magic Essence 37%, never a shard (classic's own tables give no shard below 16 either). Armor 65/35, weapons 20/80 (no
-- weapon results yet: classic's essence-first odds, without the shard). Each bracket's chances: dust, essence, shard.
-- (2.3.0-beta8, Shweep: "as for DE data, load with next build") From his own 159 disenchants on Forever (his account's
-- shared log, 6 Dec; the private repository keeps it), each bracket with at least 15 results takes his odds: armor 5 to
-- 15 (67 results) dust 81%, Lesser Magic 19%; weapons 5 to 15 (16) Lesser Magic 94%, dust 6%; armor 16 to 20 (31) dust
-- 68%, Greater Magic 26%, a Small Glimmering Shard 6%; armor 21 to 25 (20) dust 65%, essence 25%, the shard 10%, and that
-- essence was Lesser Astral every time, 1 or 2 of them, so the bracket's essence is Lesser Astral (DE.UNCOMMON; the
-- Greater Magic it had was a mistake of the table, not classic's: 2.7.5). Brackets with fewer results keep classic's
-- odds: weapons above 15 (one to seven results each), everything from 26 (eight). The amounts matched the table's
-- ranges. A player's own results still take over at CALIBRATE_AT casts.
-- (2.7.5) The public tables' odds for the rest: weapons 21 to 25 essence 75%, dust 15%, the shard 10%; from item
-- level 51 the shard is rarer (3%), and the less likely of dust and essence 22%. Shweep's measured brackets stay
-- his.
DE.UNCOMMON_CHANCES = {
	[1] = { a = { 0.81, 0.19, 0 }, w = { 0.06, 0.94, 0 } },
	[2] = { a = { 0.68, 0.26, 0.06 } },
	[3] = { a = { 0.65, 0.25, 0.10 }, w = { 0.15, 0.75, 0.10 } },
	[9] = { a = { 0.75, 0.22, 0.03 }, w = { 0.22, 0.75, 0.03 } },
	[10] = { a = { 0.75, 0.22, 0.03 }, w = { 0.22, 0.75, 0.03 } },
	[11] = { a = { 0.75, 0.22, 0.03 }, w = { 0.22, 0.75, 0.03 } },
}
-- Rare: one shard (low ones aside, below). Epic: shards below 56 (DE.EPIC_SHARD), a Nexus Crystal from 56.
DE.SHARD = {
	{ 5, 25, M.smallGlimmering }, { 26, 30, M.largeGlimmering }, { 31, 35, M.smallGlowing }, { 36, 40, M.largeGlowing },
	{ 41, 45, M.smallRadiant }, { 46, 50, M.largeRadiant }, { 51, 55, M.smallBrilliant }, { 56, 99, M.largeBrilliant },
}
DE.EPIC_CRYSTAL_FROM = 56
-- (2.7.5) An epic below 56 gives two to four shards, and never one below a Small Radiant Shard. From 56 one crystal;
-- what a raid's epics give besides (Malleable Essence of Nature from two of Forever's first raids) is not in the
-- table: Shweep, "not sure if we should generalize that", as the next raids may have another.
DE.EPIC_SHARD = { { 5, 45, M.smallRadiant, 2, 4 }, { 46, 50, M.largeRadiant, 2, 4 }, { 51, 55, M.smallBrilliant, 2, 4 } }
-- (1.8.0-beta10, Shweep's results on Forever, 15 Nov) Low blues don't always give a shard there: his three gave
-- Strange Dust x3, Greater Magic Essence x3 and a Small Glimmering Shard. (2.7.5) They go as greens do, with one
-- dust or essence more, up to item level 20, and above it always give the shard: a public table for Forever has it
-- so, and his five results fit it (until then the shard, 3 dust and 3 essence counted a third each, to item level
-- 25). The Likely results say it's an early estimate; a player's own results take over at CALIBRATE_AT casts, as
-- everywhere.
DE.FOREVER_RARE_TO = 20
-- Enchanting skill needed to disenchant, by item level.
DE.SKILL = { { 20, 1 }, { 25, 25 }, { 30, 50 }, { 35, 75 }, { 40, 100 }, { 45, 125 }, { 50, 150 }, { 55, 175 }, { 60, 200 }, { 99, 225 } }

local function bracket(list, ilvl)
	for i, b in ipairs(list) do if ilvl >= b[1] and ilvl <= b[2] then return i, b end end
end
function DE.SkillFor(ilvl) for _, s in ipairs(DE.SKILL) do if ilvl <= s[1] then return s[2] end end return 225 end
function DE.IsWeapon(rec) return rec.classID == 2 end
function DE.IsGear(rec) return rec.classID == 2 or rec.classID == 4 end

-- (1.8.0) Gear the shipped table doesn't reach (uncommon, rare or epic, past its item levels): no typical results, but a
-- bracket key of its own, so its casts are recorded and your own results take over once there are CALIBRATE_AT of them.
-- Bands of 5 item levels on the game's own edges (101 to 105 is "101"); uncommon weapons and armor count apart, as in
-- the table. The key starts with "f:", so it can't be mistaken for the table's "2:...", "3:..." and "4:..." keys.
DE.LEARN_BAND = 5
function DE:FallbackKey(rec)
	if type(rec) ~= "table" or not self.IsGear(rec) then return nil end
	local q, ilvl = tonumber(rec.quality) or 0, tonumber(rec.ilvl) or 0
	if q < 2 or q > 4 then return nil end
	if ilvl < 5 then ilvl = 5 end
	local lo = math.floor((math.floor(ilvl) - 1) / self.LEARN_BAND) * self.LEARN_BAND + 1
	if q == 2 then return ("f:2:%d:%s"):format(lo, self.IsWeapon(rec) and "w" or "a") end
	return ("f:%d:%d"):format(q, lo)
end

-- The shipped expectation: a list of { id, chance, min, max }, and the bracket key for the log.
-- (1.8.0) No bracket in the table: no list, and the fallback key (DE:FallbackKey) when the item has one.
function DE:Expectation(rec)
	if type(rec) ~= "table" then return nil end
	local q, ilvl = rec.quality or 0, rec.ilvl or 0
	if ilvl < 5 then ilvl = 5 end
	if q == 2 then
		local i, b = bracket(self.UNCOMMON, ilvl)
		if not b then return nil, self:FallbackKey(rec) end
		local weapon = self.IsWeapon(rec)
		local odds = self.UNCOMMON_CHANCES[i]
		odds = odds and odds[weapon and "w" or "a"] or (weapon and { 0.20, 0.75, 0.05 } or { 0.75, 0.20, 0.05 })
		local out = {
			{ b[3], odds[1], b[4], b[5] },   -- dust
			{ weapon and b.weapon or b[6], odds[2], b[7], b[8] },   -- essence
		}
		if odds[3] > 0 then out[#out + 1] = { b[9], odds[3], 1, 1 } end   -- shard (none below item level 16)
		return out, ("2:%d:%s"):format(i, weapon and "w" or "a")
	elseif q == 3 then
		local i, b = bracket(self.SHARD, ilvl)
		if not b then return nil, self:FallbackKey(rec) end
		if ilvl <= self.FOREVER_RARE_TO then
			-- as a green of its level, one dust or essence more (the shard stays one)
			local out = { early = true }
			for _, m in ipairs(self:Expectation({ quality = 2, ilvl = ilvl, classID = rec.classID }) or {}) do
				local more = m[1] == b[3] and 0 or 1
				out[#out + 1] = { m[1], m[2], m[3] + more, m[4] + more }
			end
			return out, ("3:%d"):format(i)
		end
		return { { b[3], 1, 1, 1 } }, ("3:%d"):format(i)
	elseif q == 4 then
		if ilvl >= self.EPIC_CRYSTAL_FROM then return { { M.nexusCrystal, 1, 1, 1 } }, "4:crystal" end
		local i, b = bracket(self.SHARD, ilvl)
		local _, e = bracket(self.EPIC_SHARD, ilvl)
		if not (b and e) then return nil, self:FallbackKey(rec) end
		return { { e[3], 1, e[4], e[5] } }, ("4:%d"):format(i)
	end
	return nil
end

------------------------------------------------------------------------
-- Your own results
------------------------------------------------------------------------
DE.LOG_VERSION = 3   -- records written before the provenance rules (betas 5 to 10) or by beta12's double-counting window read are dropped once
-- (1.9.0-beta1, Shweep: "share it between a player's characters") One log for all your characters, in the account's save
-- (BagSmithDB.deShared: the results per bracket and the learned materials). What a disenchant gives doesn't depend on
-- the character or the realm, so every character adds to it and reads from it. A character's own log from before 1.9
-- (BagSmithCharDB.deResults, deMaterials) is added in once, the first time it's read, and emptied: it can't be added twice.
local function shared()
	if type(BagSmithDB) ~= "table" then return nil end
	local s = BagSmithDB.deShared
	if type(s) ~= "table" then s = {}; BagSmithDB.deShared = s end
	if type(s.results) ~= "table" then s.results = {} end
	if type(s.materials) ~= "table" then s.materials = {} end
	if (tonumber(s.version) or 0) ~= DE.LOG_VERSION then s.results = {}; s.stats = nil; s.version = DE.LOG_VERSION end
	return s
end
DE.Shared = shared
-- (1.11.0-beta3, a player's ask: "does bagsmith have something like this?", a results window; Shweep: "In the DE
-- helper") What was disenchanted and what it was worth: how many, by quality; what the items would have sold for at
-- the time (to a vendor, at the auction house, the better of the two for each); the materials those disenchants gave;
-- and the most valuable item. One record since you logged in (DE.play, not saved) and one for all your characters,
-- beside the log they share (BagSmithDB.deShared.stats, from 1.11 on; Core/Settings.lua checks it when it loads).
-- Whole copper amounts and counts only: bounded by the kinds of material there are.
-- (1.11.0-beta5, the beta4 audit's B4-2: "reports a definitive net on incomplete data") The comparison is a matched
-- set. Every disenchant is counted (n, q, best), but what its item would have sold for joins the comparison (cn,
-- vendor, ah, ahN, ahU, alt) only when its first material is counted, so the sale side and the material side are the
-- same disenchants. ahU counts those whose item could have gone to the auction house and had no price then: with
-- any, the best sale isn't known and no winner is named. The record carries a version (v); one without it, as the
-- betas before this wrote, starts over (All Time's counts and materials come from the log and are untouched).
-- (B4-4) The version, and what a saved amount of copper and a saved count may be at most: Core/Settings.lua's, which
-- checks the record against them when it loads.
DE.STATS_VERSION = ns.DE_STATS.VERSION
DE.MONEY_MAX, DE.COUNT_MAX = ns.DE_STATS.MONEY_MAX, ns.DE_STATS.COUNT_MAX
-- (B4-4) A name fit to show in a line of text: no | code, no control character, not over-long. Else nil.
function DE.PlainName(name)
	if type(name) == "string" and #name >= 1 and #name <= 120 and not name:find("[%c|]") then return name end
end
local function newStats() return { v = DE.STATS_VERSION, n = 0, q = {}, cn = 0, vendor = 0, ah = 0, ahN = 0, ahU = 0, alt = 0, mats = {} } end
DE.NewStats = newStats
function DE:Stats()
	local s = shared()
	if not s then return newStats() end
	local st = s.stats
	if type(st) ~= "table" or st.v ~= DE.STATS_VERSION then st = newStats(); s.stats = st end
	if type(st.q) ~= "table" then st.q = {} end
	if type(st.mats) ~= "table" then st.mats = {} end
	for _, k in ipairs({ "n", "cn", "vendor", "ah", "ahN", "ahU", "alt" }) do st[k] = tonumber(st[k]) or 0 end
	return st
end
-- (1.11.0-beta6, the beta5 re-audit's B5-2: "A gross AH winner can be a net loss") What an auction house sale leaves
-- after its cut, in whole copper: the same cut the Helper's own recommendation takes (DE:Verdict). Whole-number
-- arithmetic, so equal amounts stay equal after it.
function DE.AfterCut(v)
	v = tonumber(v)
	if not v or v ~= v or v <= 0 then return 0 end
	local keep = 100 - DE.DecimalHundredths(DE.AH_CUT)   -- 95
	return math.floor((math.min(v, DE.MONEY_MAX - 1) * keep + 50) / 100)
end
-- A disenchant that succeeded: counted in both records, and what its item would have sold for kept with the cast
-- (c.sale) until its materials show up.
function DE:NoteDisenchanted(e, c)
	if type(e) ~= "table" then return end
	local q = tonumber(e.quality) or 0
	local vendor = math.min(math.floor((tonumber(e.vendor) or 0) + 0.5), DE.MONEY_MAX - 1)
	-- (1.11.0-beta6, B5-2) the auction price after the cut: what the sale would have paid, like the vendor price
	local ah = tonumber(e.ah) and DE.AfterCut(math.min(math.floor(e.ah + 0.5), DE.MONEY_MAX - 1)) or nil
	local worth = math.max(vendor, ah or 0)
	local function add(st)
		st.n = st.n + 1
		st.q[q] = (st.q[q] or 0) + 1
		if worth > 0 and e.itemID and (type(st.best) ~= "table" or worth > (tonumber(st.best.worth) or 0)) then
			st.best = { id = e.itemID, name = DE.PlainName(e.name), q = q, vendor = vendor, ah = ah, worth = worth }
		end
	end
	self.play = self.play or newStats()
	add(self.play); add(self:Stats())
	-- no auction price, for an item that could have been auctioned (a soulbound one never could: its vendor price is
	-- the whole answer)
	if type(c) == "table" then c.sale = { vendor = vendor, ah = ah, worth = worth, unknown = (ah == nil and not e.bound) or nil } end
end
-- The cast's first material was counted: its item's sale values join the comparison, once.
function DE:NoteMatched(c)
	if type(c) ~= "table" or c.matched or type(c.sale) ~= "table" then return end
	c.matched = true
	local w = c.sale
	local function add(st)
		st.cn = (st.cn or 0) + 1
		st.vendor = (st.vendor or 0) + w.vendor
		if w.ah then st.ah = (st.ah or 0) + w.ah; st.ahN = (st.ahN or 0) + 1 end
		if w.unknown then st.ahU = (st.ahU or 0) + 1 end
		st.alt = (st.alt or 0) + w.worth
	end
	self.play = self.play or newStats()
	add(self.play); add(self:Stats())
end
-- A material counted for a cast: the same amount in both records.
function DE:NoteMaterial(id, count)
	if not (id and (tonumber(count) or 0) > 0) then return end
	self.play = self.play or newStats()
	self.play.mats[id] = (self.play.mats[id] or 0) + count
	local st = self:Stats()
	st.mats[id] = (st.mats[id] or 0) + count
end
function DE:MergeCharacter()
	local s = shared()
	if not (s and ns.cdb) then return end
	local own = ns.cdb.deResults
	if type(own) == "table" and next(own) then
		if (tonumber(ns.cdb.deResultsVersion) or 0) == self.LOG_VERSION then
			for key, e in pairs(own) do
				if type(key) == "string" and type(e) == "table" then
					local t = s.results[key]
					if type(t) ~= "table" then t = { n = 0, mats = {}, seen = {} }; s.results[key] = t end
					t.mats, t.seen = t.mats or {}, t.seen or {}
					t.n = (t.n or 0) + (tonumber(e.n) or 0)
					for id, c in pairs(e.mats or {}) do t.mats[id] = (t.mats[id] or 0) + c end
					for id, c in pairs(e.seen or {}) do t.seen[id] = (t.seen[id] or 0) + c end
				end
			end
			ns:Debug("Disenchant Helper: this character's results were added to the log your characters share")
		else
			ns:Print(L["Disenchant Helper: the learned results from the beta builds were cleared (they could include loot that was not the helper's); estimates start from the typical results again."])
		end
	end
	ns.cdb.deResults, ns.cdb.deResultsVersion = {}, self.LOG_VERSION
	if type(ns.cdb.deMaterials) == "table" then for id in pairs(ns.cdb.deMaterials) do s.materials[id] = true end end
	ns.cdb.deMaterials = {}
end
function DE:Log()
	local s = shared()
	if not s then return {} end
	local c = ns.cdb
	if c and ((type(c.deResults) == "table" and next(c.deResults)) or (type(c.deMaterials) == "table" and next(c.deMaterials))
		or (tonumber(c.deResultsVersion) or 0) ~= self.LOG_VERSION) then
		self:MergeCharacter()
	end
	return s.results
end
-- Record one cast's loot (a list of { id, count }) against its bracket key.
function DE:Record(key, loot)
	if not key then return end
	local log = self:Log()
	local e = log[key]
	if type(e) ~= "table" then e = { n = 0, mats = {} }; log[key] = e end
	e.n = (e.n or 0) + 1
	e.seen = e.seen or {}
	for _, l in ipairs(loot or {}) do
		if l.id and (l.count or 0) > 0 then e.mats[l.id] = (e.mats[l.id] or 0) + l.count; e.seen[l.id] = (e.seen[l.id] or 0) + 1 end
	end
	ns:Debug("Disenchant Helper: recorded cast %d for bracket %s (%d material%s)", e.n, key, #(loot or {}), #(loot or {}) == 1 and "" or "s")
end
-- One material arriving for the cast already counted under its key (the loot chat reports them one line at a time).
function DE:RecordMaterial(key, id, count)
	if not (key and id) then return end
	local e = self:Log()[key]
	if type(e) ~= "table" then return end
	e.seen = e.seen or {}
	e.mats[id] = (e.mats[id] or 0) + (count or 1)
	e.seen[id] = (e.seen[id] or 0) + 1
	ns:Debug("Disenchant Helper: %s x%d from the cast under bracket %s", self.MatName(id), count or 1, key)
end
DE.LOOT_WINDOW = 5   -- seconds after a cast during which loot lines belong to it (closed sooner by the loot window closing or the item leaving)
-- Only disenchant materials are ever attributed to a cast: a pickup that happens to land in the window is not.
local MATERIAL = {}
for _, id in pairs(M) do MATERIAL[id] = true end
DE.MATERIAL = MATERIAL
-- (1.8.0) Materials the table doesn't list (a server can add new ones), learned by item ID from the cast's own loot
-- window and kept beside the learned results, shared by your characters (1.9.0-beta1: BagSmithDB.deShared.materials). From then on the loot
-- chat counts them too. Forgetting the learned results keeps them: they say what a material is, not what to expect.
function DE:LearnedMaterials()
	local s = shared()
	if not s then return {} end
	self:Log()   -- (1.9.0-beta1) a character's own learned materials join the shared ones first
	return s.materials
end
function DE:LearnMaterial(id)
	id = tonumber(id)
	if not id or id <= 0 or id ~= math.floor(id) or MATERIAL[id] then return false end
	local learned = self:LearnedMaterials()
	if learned[id] then return false end
	learned[id] = true
	-- ask the game for its name and quality now, so the likely results can show them (nothing waits on it)
	if C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then pcall(C_Item.RequestLoadItemDataByID, id) end
	ns:Debug("Disenchant Helper: learned a new material, %s", self.MatName(id))
	return true
end
function DE:IsMaterial(id) return MATERIAL[id] == true or self:LearnedMaterials()[id] == true end
-- (1.8.0) An item's class and subclass by ID, from the game's instant item info; nil when the client can't say.
local function classOf(id)
	local f = (C_Item and C_Item.GetItemInfoInstant) or GetItemInfoInstant
	if type(f) ~= "function" then return nil end
	local ok, _, _, _, _, _, classID, subClassID = pcall(f, id)
	if not ok then return nil end
	return tonumber(classID), tonumber(subClassID)
end
DE.ClassOf = classOf
-- (1.8.0) Whether the game calls the item an enchanting reagent: Trade Goods, Enchanting. By the client's own names when
-- it has them, else by the numbers Shweep's test showed on Forever (15 Nov: Greater Magic Essence is class 7, subclass
-- 12; Enum.ItemClass.Tradegoods is 7 there, Enum.ItemTradeGoodsSubclass.Enchanting is missing). An item whose class
-- can't be read answers no.
DE.TRADE_GOODS, DE.ENCHANTING_SUBCLASS = 7, 12
function DE.EnchantingReagent(id)
	local E = type(Enum) == "table" and Enum or {}
	local tradeGoods = type(E.ItemClass) == "table" and tonumber(E.ItemClass.Tradegoods) or DE.TRADE_GOODS
	local enchanting = type(E.ItemTradeGoodsSubclass) == "table" and tonumber(E.ItemTradeGoodsSubclass.Enchanting) or DE.ENCHANTING_SUBCLASS
	local classID, subClassID = classOf(id)
	return classID ~= nil and classID == tradeGoods and subClassID == enchanting
end
-- (1.8.0) Whether a material reported outside the cast's own loot window (a loot chat line, or a window that can't be
-- the cast's) is the cast's: a material BagSmith knows (shipped, learned, or an enchanting reagent by the game's word),
-- and one this cast can produce. A material is one it can produce when the table says so, when it's one the table
-- can't know about (learned, or a reagent the table doesn't list), or when this bracket's own results have had it.
-- A shipped material the table puts in other brackets, never seen in this one, stays somebody else's.
function DE:Attributable(c, id)
	if not (c and id) then return false end
	local shipped, learned = MATERIAL[id] == true, self:LearnedMaterials()[id] == true
	local reagent = not (shipped or learned) and self.EnchantingReagent(id)
	if not (shipped or learned or reagent) then return false end   -- somebody else's loot, or a pickup: not the cast's
	if not c.allowed or c.allowed[id] or learned or reagent then return true end
	local e = c.key and self:Log()[c.key]
	return type(e) == "table" and type(e.seen) == "table" and (tonumber(e.seen[id]) or 0) > 0
end
-- One tally per cast, whichever source reports first: a second report of the same material adds only what
-- exceeds the first (the loot chat and the loot window describe the same materials).
-- (1.8.0) "window" is the cast's own loot window (DE:OnLootOpened sets aside one that can't be): whatever it holds is
-- the cast's, and a material the table doesn't list is learned. Every other report must be DE:Attributable.
function DE:Tally(c, id, count, source, learn)
	if not (c and id) then return false end
	-- (1.8.0) learn: only from the cast's own window (DE:OnLootOpened); a window that can't be shown to be the cast's
	-- teaches nothing, and its materials pass DE:Attributable there first
	if source == "window" then if learn then self:LearnMaterial(id) end
	elseif not self:Attributable(c, id) then return false end
	count = tonumber(count) or 1
	-- the chat reports receipts, which add up (two lines of 1 and 2 are 3); the loot window reports a snapshot of
	-- what it holds, and the game may show the same window more than once (LOOT_READY, then LOOT_OPENED), so a
	-- window read replaces: the largest snapshot seen stands. The recorded amount is the larger source's total,
	-- since the two describe the same loot.
	c.bySource = c.bySource or { chat = {}, window = {} }
	if source == "window" then c.bySource.window[id] = math.max(c.bySource.window[id] or 0, count)
	else c.bySource.chat[id] = (c.bySource.chat[id] or 0) + count end
	count = math.max(c.bySource.chat[id] or 0, c.bySource.window[id] or 0)
	c.tally = c.tally or {}
	local prev = c.tally[id] or 0
	if count <= prev then return false end
	local delta = count - prev
	local e = self:Log()[c.key]
	if type(e) == "table" then
		e.seen = e.seen or {}
		e.mats[id] = (e.mats[id] or 0) + delta
		if prev == 0 then e.seen[id] = (e.seen[id] or 0) + 1 end
	end
	self.session = self.session or { done = 0, mats = {} }
	self.session.mats[id] = (self.session.mats[id] or 0) + delta
	self:NoteMatched(c)             -- (1.11.0-beta5, B4-2) its item joins the comparison with its first material
	self:NoteMaterial(id, delta)   -- (1.11.0-beta3) the Results view's records
	c.tally[id] = count
	ns:Debug("Disenchant Helper: %s x%d from the cast under bracket %s", self.MatName(id), delta, c.key)
	return true
end
function DE:CloseCast(why)
	if not self.castOpen then return end
	ns:Debug("Disenchant Helper: attribution closed (%s) at +%.1fs", why or "done", GetTime() - (self.castOpen.at or 0))
	self.castOpen = nil
	-- (1.11.0-beta6, B5-3) an open Results view was holding its winner back for this: drawn again now (after combat, if in it)
	if self.view == "results" and self.frame and self.frame:IsShown() then self:Paint() end
end
-- The loot chat's own patterns, built from the game's strings ("You receive loot: %s." and "...%sx%d.").
local lootPatterns
local function buildLootPatterns()
	lootPatterns = {}
	local function pat(fmt, multi, pushed)
		if type(fmt) ~= "string" then return end
		local p = fmt:gsub("%%", "%%%%"):gsub("%%%%s", "(.+)"):gsub("%%%%d", "(%%d+)")
		p = p:gsub("%.$", "%%.?")
		lootPatterns[#lootPatterns + 1] = { "^" .. p, multi, pushed }
	end
	-- (1.11.0-beta8) each remembers which of the game's two forms it is: "You receive loot" (taken from a loot
	-- window) or "You receive item" (pushed: made, handed over, taken from mail)
	pat(LOOT_ITEM_SELF_MULTIPLE, true, false); pat(LOOT_ITEM_PUSHED_SELF_MULTIPLE, true, true)
	pat(LOOT_ITEM_SELF, false, false); pat(LOOT_ITEM_PUSHED_SELF, false, true)
end
function DE.ParseLootLine(msg)
	if not lootPatterns then buildLootPatterns() end
	for _, p in ipairs(lootPatterns) do
		local link, count = msg:match(p[1])
		if link then
			local id = tonumber(link:match("item:(%d+)"))
			if id then return id, p[2] and tonumber(count) or 1, p[3] and true or false end
		end
	end
end
function DE:OnLootChat(msg)
	local c = self.castOpen
	if not (c and msg) then return end
	if (GetTime() - c.at) > self.LOOT_WINDOW then self:CloseCast(L["window passed"]); return end
	local id, count, pushed = self.ParseLootLine(msg)
	if not id then return end
	if not self:Attributable(c, id) then return end   -- somebody else's loot, or a pickup: not the cast's (1.8.0: learned materials count)
	-- (1.11.0-beta8, the beta7 re-audit's B7-1: "The longer attribution window can record loot from a different
	-- source") Two receipts are not the cast's, and /bs debug says which and when:
	--   once the cast's OWN loot window has been read, that window is the cast's loot and a receipt adds nothing;
	--   a "You receive item" receipt (the form of something made, handed over or taken from mail) is never a
	--   disenchant's. (1.11.0-beta9, the beta8 re-audit's B8-2, on Shweep's trace from the game, 27 Nov, auto-loot on
	--   and off: a disenchant's loot comes from its own loot window and is announced as "You receive loot"; "You
	--   receive item" never came. beta8 still counted that form for a second after the item left its slot.)
	--   A "You receive loot" receipt, the form of a loot window's own, still counts for the cast's five seconds.
	local when, form = GetTime() - c.at, pushed and L["receive item"] or "receive loot"
	if c.ownWindow then
		ns:Debug("Disenchant Helper: receipt at +%.1fs, %s x%d (\"%s\"): not counted, the cast's own loot window was read", when, self.MatName(id), count, form)
		return
	end
	if pushed then
		ns:Debug("Disenchant Helper: receipt at +%.1fs, %s x%d (\"%s\"): not counted, a disenchant's loot is never announced that way", when, self.MatName(id), count, form)
		return
	end
	ns:Debug("Disenchant Helper: receipt at +%.1fs, %s x%d (\"%s\")", when, self.MatName(id), count, form)
	if self:Tally(c, id, count, "chat") and self.frame and self.frame:IsShown() then self:Paint() end
end
-- Expected quantity of each material per cast: the shipped chances, or your own averages once a bracket
-- has enough casts. Returns a list of { id, perCast } and "estimate" or "yours" with the count.
-- (1.8.0) An item with no table but a fallback key: your own results once that key has enough casts; before then no list,
-- "learning", the count so far and the key (so the cast is still recorded, and the prices and verdict stay as with no
-- table: no materials value).
function DE:Expected(rec)
	local shipped, key = self:Expectation(rec)
	if not key then return nil end
	local e = self:Log()[key]
	if type(e) == "table" and (e.n or 0) >= self.CALIBRATE_AT then
		local out = {}
		for id, total in pairs(e.mats or {}) do out[#out + 1] = { id, total / e.n, seen = (e.seen and e.seen[id]) or 0 } end
		table.sort(out, function(a, b) return a[2] > b[2] end)
		return out, "yours", e.n, key
	end
	if not shipped then return nil, "learning", type(e) == "table" and (e.n or 0) or 0, key end
	local out = {}
	for _, m in ipairs(shipped) do out[#out + 1] = { m[1], m[2] * (m[3] + m[4]) / 2, chance = m[2], min = m[3], max = m[4] } end
	return out, "estimate", type(e) == "table" and e.n or 0, key
end

------------------------------------------------------------------------
-- Prices and verdicts
------------------------------------------------------------------------
-- (1.8.0) Guarded: a client whose item info throws for an item it doesn't know answers nothing, like an item not loaded yet.
local function infoResult(ok, ...) if ok then return ... end end
local function itemInfo(id)
	local f = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if type(f) ~= "function" then return nil end
	return infoResult(pcall(f, id))
end
-- (1.8.0-beta4, Shweep's screenshot: "item 10978" under Likely results, the tooltip right) A material the game hasn't
-- loaded yet has no name. Its data is asked for once, and when it arrives the open Helper and Exclusion List paint
-- again (GET_ITEM_INFO_RECEIVED, below); until then the row reads "item <id>".
DE.waitingNames = {}
function DE.NoteMissingName(id)
	if type(id) ~= "number" or DE.waitingNames[id] then return end
	DE.waitingNames[id] = true
	if C_Item and type(C_Item.RequestLoadItemDataByID) == "function" then pcall(C_Item.RequestLoadItemDataByID, id) end
end
function DE.MatName(id)
	local name = itemInfo(id)
	if name then return name end
	DE.NoteMissingName(id)
	return "item " .. tostring(id)
end
function DE:OnItemInfo(id)
	if not (id and self.waitingNames[id]) then return end
	self.waitingNames[id] = nil
	ns:NextFrame("de:names", function()
		if self.frame and self.frame:IsShown() then self:Refresh() end
		if self.neverFrame and self.neverFrame:IsShown() then self:RefreshNeverWindow() end
	end)
end
function DE.Money(v) if ns.Money then local s = ns.Money(v); if s ~= "" then return s end end return (GetCoinTextureString and GetCoinTextureString(v)) or tostring(v) end

-- Per material: the AH price, or nil. The materials' value is nil when any price is missing (and which).
function DE:MatsValue(rec)
	local list, basis, n, key = self:Expected(rec)
	if not list then return nil, "no-table" end
	if not (ns.AH and ns.AH:Available()) then return nil, "no-auctionator" end
	local total, missing = 0, nil
	for _, m in ipairs(list) do
		local p = ns.AH:Price({ itemID = m[1], link = "item:" .. m[1] })
		if not p then missing = missing or m[1]
		else total = total + p * m[2] end
	end
	if missing then return nil, "no-price", missing, basis, n end
	return math.floor(total + 0.5), nil, nil, basis, n
end

-- The recommendation for an entry: "de", "ah" (the AH is the better sale), "vendor", "unknown" (a material's
-- price is missing), "call" (no Auctionator: nothing to compare against).
-- (1.6.0-beta8, Shweep) Compared on what you'd pocket: the faction auction house keeps 5% of a sale, so AH prices, the
-- item's and its materials', count 95% (BagSmith counts the faction house's cut only). Selling at the AH is recommended
-- only when that beats the vendor by Selling at the AH Must Beat the Vendor By (20%), for the listing, the deposit and
-- the wait. While leveling Enchanting (DE:Leveling), the materials are worth their full price (you'd use them, or have
-- to buy them) and (1.6.0-beta10, Shweep) disenchanting wins even when they're worth up to 10% less than the best sale
-- (DE.LEVELING_LEEWAY): a little gold for not buying the materials and not waiting on a sale.
-- (1.6.0-beta9, the beta8 audit's B8 R1) Compared exactly: values in hundredths of copper (the cut as a whole percent),
-- margins in whole percents, so a tie is a tie and counts as enough ("at least"). In floating point 24c after the cut
-- (22.8) and 19c plus 20% (22.8) could straddle each other. The game's own rounding of a sale to whole copper isn't
-- modeled: the comparison is the stated 95%.
-- (1.6.0-beta10, the beta9 audit) Prices are taken to whole hundredths of a copper first (B9 A1: a price addon could
-- quote 8.8c; Shweep's choice), exact for any amount the game can hold. A margin off the Settings steps (only an import
-- can save one) rounds half up to a whole percent (B9 R2: 14.5% is 15%). Nothing shown changes, and no price is rounded
-- anywhere else.
-- (1.6.0-beta11, the beta10 audit's B10 A1 and A2; Shweep: decimal half up) Both round from the number as written, to
-- 14 significant digits (as Lua writes it), so a decimal half always rounds up: 8200.005c is 8200.01c, 14.5% is 15%,
-- and 14.4999999995% is 14%. Multiplying first can land a decimal half just below it in floating point (8200.005 x 100
-- is 820000.49999...), which rounded down; beta10's tiny allowance for margins rounded a value just below a half up. A
-- number Lua writes with an exponent (far beyond any price or margin, or below 0.0001) is rounded the plain way.
DE.AH_CUT = 0.05
DE.LEVELING_LEEWAY = 10   -- whole percent
local function decimalHundredths(v)
	local int, frac = ("%.14g"):format(v):match("^(%d+)%.?(%d*)$")
	if not int then return math.floor(v * 100 + 0.5) end
	frac = frac .. "000"
	local n = tonumber(int .. frac:sub(1, 2))
	if tonumber(frac:sub(3, 3)) >= 5 then n = n + 1 end
	return n
end
DE.DecimalHundredths = decimalHundredths
local function wholePct(x, default)
	x = tonumber(x)
	if x == nil or x ~= x then x = default end
	return decimalHundredths(x)
end
local function hundredths(v)
	v = tonumber(v)
	if v == nil or v ~= v then return 0 end
	return decimalHundredths(v)
end
-- (2.7.5) The sums behind it, in ten-thousandths of a copper: the vendor's price, the AH's after its cut, the materials
-- (after the cut too, in full while leveling), the best sale, and the two margins. DE:NearMiss tells the player from
-- these, so what it says is what was compared.
local function sums(self, entry)
	local db = ns.db or {}
	local keep = 100 - wholePct(DE.AH_CUT, 0.05)          -- 95
	local leveling = self:Leveling()
	local margin = leveling and -DE.LEVELING_LEEWAY or wholePct(db.deMargin, 0.10)
	local vendor, ahNet = hundredths(entry.vendor) * 100, (entry.bound and 0 or hundredths(entry.ah)) * keep   -- (bound: no AH sale)
	local mats = hundredths(entry.mats) * (leveling and 100 or keep)
	return vendor, ahNet, mats, math.max(vendor, ahNet), margin, wholePct(db.deAhMargin, 0.20)
end
function DE:Verdict(entry)
	if not (ns.AH and ns.AH:Available()) then return "call" end
	if entry.mats == nil then return "unknown" end
	local vendor, ahNet, mats, best, margin, ahMargin = sums(self, entry)
	if mats > 0 and mats * 100 >= best * (100 + margin) then return "de" end
	if ahNet > vendor and ahNet * 100 >= vendor * (100 + ahMargin) then return "ah" end
	return "vendor"
end
-- (2.7.5, Shweep, of a blue at Vendor 69s 86c with materials of 79s 95c: "curious, why for first item does it suggest to
-- Vendor?", "I feel like it is not obvious") Disenchanting would pay more than the best sale, by less than 'Disenchant Must
-- Beat Selling By' asks: nil when that isn't so, else what the player is told. more: how much, a whole percent, never the
-- margin itself (9.6% under a margin of 10 is 9%). overAH: the best sale is the AH's, itself short of its own margin, so
-- the suggestion is the vendor; ahMore is how much the AH pays over the vendor. Money in copper.
function DE:NearMiss(entry)
	if type(entry) ~= "table" or entry.held or entry.mats == nil or not (ns.AH and ns.AH:Available()) then return nil end
	if entry.verdict ~= "vendor" and entry.verdict ~= "ah" then return nil end
	local vendor, ahNet, mats, best, margin, ahMargin = sums(self, entry)
	-- (past the margin too: a setting or the Enchanting skill changed since the list was worked out, and Disenchant is next)
	if best <= 0 or mats <= best or mats * 100 >= best * (100 + margin) then return nil end
	local function pct(a, b, under)
		local v = math.min(math.floor((a / b - 1) * 100 + 0.5), under - 1)
		return v >= 1 and ("%d%%"):format(v) or L["less than 1%"]
	end
	local function copper(v) return math.floor(v / 10000 + 0.5) end
	local overAH = entry.verdict == "vendor" and ahNet > vendor
	return { more = pct(mats, best, margin), margin = margin, overAH = overAH, ahMore = overAH and vendor > 0 and pct(ahNet, vendor, ahMargin) or nil,
		ahMargin = ahMargin, vendor = copper(vendor), ah = copper(ahNet), mats = copper(mats) }
end
-- The one short line under the recommendation; the sums are in the item's tooltip (DE:WhyTip).
function DE:WhyLine(entry)
	local m = self:NearMiss(entry)
	if not m then return "" end
	if m.overAH then return L["Disenchanting beats the AH by %s. You ask for %d%%."]:format(m.more, m.margin) end
	return L["Disenchanting pays %s more. You ask for %d%%."]:format(m.more, m.margin)
end
function DE:WhyTip(tt, entry)
	local m = self:NearMiss(entry)
	if not m then return end
	ns.TipLine(tt, L["Why %s:"]:format(self.VERDICT_TEXT[entry.verdict]), 1, 0.82, 0)
	if m.vendor > 0 then tt:AddDoubleLine(L["Vendor"], self.Money(m.vendor), 0.9, 0.9, 0.9, 1, 1, 1) end
	if m.ah > 0 then tt:AddDoubleLine(L["The item, after the auction house's 5% cut"], self.Money(m.ah), 0.9, 0.9, 0.9, 1, 1, 1) end
	tt:AddDoubleLine(L["Its materials, after the auction house's 5% cut"], self.Money(m.mats), 0.9, 0.9, 0.9, 1, 1, 1)
	if m.overAH then
		ns.TipLine(tt, L["Disenchanting beats the AH by %s. You ask for %d%%."]:format(m.more, m.margin), 0.9, 0.9, 0.9, true)
		if m.ahMore then ns.TipLine(tt, L["The AH beats the vendor by %s. You ask for %d%%."]:format(m.ahMore, m.ahMargin), 0.9, 0.9, 0.9, true) end
	else ns.TipLine(tt, L["Disenchanting pays %s more. You ask for %d%%."]:format(m.more, m.margin), 0.9, 0.9, 0.9, true) end
	ns.TipLine(tt, " ")
end
-- (2.7.3, Shweep, of the helper with no auction prices yet: "all this text shows up about no price yet, that looks
-- terrible ... a simple ? with a tool tip that uses less space is better") A price not known yet is DE.NO_PRICE in the
-- list's AH, Mats and Rec. Action columns and on the item's values line; the item's tooltip (DE:RowTip) says what is
-- missing and how to get it. The words were "no price yet", "No price yet" and "No price yet for <material>": too long
-- for their columns, and on the item's line they ran into the likely results beside it.
DE.NO_PRICE = "?"
DE.VERDICT_TEXT = { de = L["Disenchant"], ah = L["Sell at AH"], vendor = L["Vendor"], sell = L["Sell"], unknown = DE.NO_PRICE, call = L["Your call"] }
-- One line per material: a range and rough odds from the shipped table, or your own averages and how often
-- the material showed up. The heading says which it is.
-- (1.8.0) An item with no table, still short of enough of your own results: one line saying how far along it is, no
-- result rows, "learning" as the basis.
function DE:LearningText(n)
	return L["Still learning: %d of %d disenchants in this range."]:format(tonumber(n) or 0, self.CALIBRATE_AT)
end
function DE:LikelyLines(rec)
	local list, basis, n = self:Expected(rec)
	if basis == "learning" then return { self:LearningText(n) }, L["learning from your results"], basis, n, {} end
	if not list then return nil end
	local lines, parts = {}, {}
	for _, m in ipairs(list) do
		local rest
		if basis == "yours" then
			rest = L[": %.1f per cast, in %d of %d"]:format(m[2], m.seen or 0, n)
		else
			local qty = m.min == m.max and tostring(m.min) or L["%d to %d"]:format(m.min, m.max)
			rest = L[": %s, about %d%%"]:format(qty, math.floor(m.chance * 100 + 0.5))
		end
		lines[#lines + 1] = self.MatName(m[1]) .. rest
		parts[#parts + 1] = { id = m[1], rest = rest }   -- (1.7.3-beta5) the result rows: a linked name, then the rest
	end
	local head = basis == "yours" and L["from %d of your results"]:format(n) or L["DE estimate, %d of %d in this range"]:format(n or 0, self.CALIBRATE_AT)
	-- (1.8.0-beta10) an estimate from only a few Forever results says so
	if basis == "estimate" then
		local shipped = self:Expectation(rec)
		if shipped and shipped.early then head = L["early Forever estimate, %d of %d in this range"]:format(n or 0, self.CALIBRATE_AT) end
	end
	return lines, head, basis, n, parts
end

------------------------------------------------------------------------
-- Eligibility
------------------------------------------------------------------------
function DE:Never()
	if not ns.cdb then return {} end
	if type(ns.cdb.deNever) ~= "table" then ns.cdb.deNever = {} end
	return ns.cdb.deNever
end
function DE:NeverList()
	local out = {}
	for id in pairs(self:Never()) do
		local name = itemInfo(id)
		if not name then DE.NoteMissingName(id) end
		out[#out + 1] = { id = id, name = name or ("Item " .. id) }
	end
	table.sort(out, function(a, b) return a.name < b.name end)
	return out
end
function DE:Unnever(id)
	self:Never()[id] = nil
	if self.frame and self.frame:IsShown() then self:Refresh() end
	self:RefreshNeverWindow()
	if ns.SettingsPanel and ns.SettingsPanel.frame and ns.SettingsPanel.frame:IsShown() then ns.SettingsPanel:Refresh() end
end
local NW, NROW = 300, 24
function DE:NeverWindow()
	local f = self.neverFrame
	if f then return f end
	f = CreateFrame("Frame", "BagSmithDisenchantNever", UIParent, "BackdropTemplate")
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta5) with a controller
	f.ctlPage = true   -- (2.7.3-beta2) Up and Down keep to the list's rows while it has any that way (C:PagePick)
	f:SetSize(NW, 360); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
	if f.SetToplevel then f:SetToplevel(true) end
	f.closeX = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Close"], function() f:Hide() end)
	ns.WindowCloseIcon(f.closeX)   -- (2.0.0-beta19) the larger X every window's close button wears
	f.closeX:SetSize(18, 18); f.closeX:SetPoint("TOPRIGHT", -10, -10)
	f:SetPoint("CENTER", UIParent, "CENTER", 0, 40)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 12, -12); f.title:SetText(L["DE Exclusion List"])
	f.sub = f:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -3)
	f.sub:SetWidth(NW - 24); f.sub:SetJustifyH("LEFT")
	f.search = CreateFrame("EditBox", "BagSmithDisenchantNeverSearch", f, "SearchBoxTemplate")
	f.search:SetSize(NW - 32, 22); f.search:SetAutoFocus(false); f.search:SetPoint("TOPLEFT", 18, -58)
	f.search:SetScript("OnTextChanged", function(box) if SearchBoxTemplate_OnTextChanged then SearchBoxTemplate_OnTextChanged(box) end; DE:RefreshNeverWindow() end)
	-- (2.5.0-beta12) the controller keyboard: the list's title, and suggestions from the names on it
	f.search.bsSearch, f.search.bsTitle = true, L["DE Exclusion List"]
	f.search.bsSuggest = function()
		local names = {}
		for _, e in ipairs(DE:NeverList() or {}) do if e.name then names[#names + 1] = e.name end end
		return { names = names, phrase = true }
	end
	f.search:SetScript("OnEscapePressed", function(box) box:SetText(""); box:ClearFocus() end)
	f.scroll = CreateFrame("ScrollFrame", "BagSmithDisenchantNeverScroll", f, "UIPanelScrollFrameTemplate")
	f.scroll:SetPoint("TOPLEFT", 10, -88); f.scroll:SetPoint("BOTTOMRIGHT", -30, 44)
	f.child = CreateFrame("Frame", nil, f.scroll); f.child:SetSize(NW - 44, 1); f.scroll:SetScrollChild(f.child)
	ns.WheelStep(f.scroll, NROW * ns.WHEEL_ROWS)   -- (1.7.5-beta1) the wheel: two rows a notch (Init.lua, ns.WheelStep)
	f.rows = {}
	f.empty = f:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.empty:SetPoint("TOPLEFT", 16, -96)
	f.empty:SetWidth(NW - 32); f.empty:SetJustifyH("LEFT")
	f.close = ns.TextButton(f, L["Close"], 70, function() f:Hide() end); f.close:SetHeight(22); f.close:SetPoint("BOTTOMRIGHT", -12, 12)
	f.classicSpec = ns.Classic.DialogSpec(f, { hide = { f.closeX }, restore = function() ns.Skins:ApplyBackdrop(f); local s = ns.Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	ns.Skins:Register(f, function(fr)
		ns.Skins:ApplyBackdrop(fr); local s = ns.Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading)); fr.sub:SetTextColor(unpack(s.muted)); fr.empty:SetTextColor(unpack(s.muted))
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
	end)
	f:Hide()
	ns:CloseOnEscape(f, function() f:Hide() end)   -- (1.5.4) Escape closes it like its Close button
	ns:CombatWindow(f)   -- (1.5.6) fades in combat like the bags window
	self.neverFrame = f
	return f
end
local function neverRow(f, i)
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Frame", nil, f.child); r:SetSize(NW - 44, NROW - 2)
	r:EnableMouse(true)
	r.icon = r:CreateTexture(nil, "ARTWORK"); r.icon:SetSize(18, 18); r.icon:SetPoint("LEFT", 2, 0)
	r.name = r:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); r.name:SetPoint("LEFT", r.icon, "RIGHT", 6, 0)
	r.name:SetPoint("RIGHT", -28, 0); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
	r.remove = ns.IconButton(r, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Remove from your DE Exclusion List"], function(b) DE:Unnever(b:GetParent().id) end)
	r.remove:SetSize(16, 16); r.remove:SetPoint("RIGHT", -4, 0)
	r:SetScript("OnEnter", function(self) if self.id and ns.TooltipsOK() then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show() end end)
	r:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.rows[i] = r
	return r
end
function DE:RefreshNeverWindow()
	local f = self.neverFrame
	if not (f and f:IsShown()) then return end
	local all = self:NeverList()
	local text = ns.Lower(f.search:GetText() or "")
	local list = {}
	for _, e in ipairs(all) do if text == "" or ns.Lower(e.name):find(text, 1, true) then list[#list + 1] = e end end
	f.sub:SetText(ns.LN("%d item on your DE Exclusion List.", "%d items on your DE Exclusion List.", #all):format(#all))
	for i, e in ipairs(list) do
		local r = neverRow(f, i)
		r.id = e.id
		local icon = (C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(e.id)) or (C_Item and C_Item.GetItemInfoInstant and select(5, C_Item.GetItemInfoInstant(e.id)))
		r.icon:SetTexture(icon)
		r.name:SetText(e.name); r.name:SetTextColor(unpack(ns.Skins:Current().text))
		r:ClearAllPoints(); r:SetPoint("TOPLEFT", f.child, "TOPLEFT", 0, -(i - 1) * NROW); r:Show()
	end
	for i = #list + 1, #f.rows do f.rows[i]:Hide() end
	f.child:SetHeight(math.max(1, #list * NROW))
	f.empty:SetShown(#list == 0)
	f.empty:SetText(#all == 0 and L["Your DE Exclusion List is empty. Use Exclude in the helper to add items."] or L["No items match."])
end
function DE:ManageNever()
	local f = self:NeverWindow()
	f.search:SetText("")
	ns:OpenDialog(f, 0, 40)   -- (2.4.0-beta1) in front of Settings, never over another list
	self:RefreshNeverWindow()
end
function DE:ClearNever() local t = self:Never(); for id in pairs(t) do t[id] = nil end; if self.frame and self.frame:IsShown() then self:Refresh() end; self:RefreshNeverWindow() end

function DE:Known()
	if type(IsSpellKnown) == "function" then local ok, v = pcall(IsSpellKnown, self.SPELL_ID); if ok then return v == true end end
	if type(IsPlayerSpell) == "function" then local ok, v = pcall(IsPlayerSpell, self.SPELL_ID); if ok then return v == true end end
	return false
end
-- (1.5.3) The skill line's name as the game spells it in the player's language: the Enchanting profession spell's
-- name (Apprentice, Journeyman, Expert, Artisan), from C_Spell or GetSpellInfo; English as the last resort. It was
-- only the English name, so on a game in another language the skill was never found.
DE.PROFESSION_SPELL_IDS = { 7411, 7412, 7413, 13920 }
local function professionNames()
	local names = {}
	for _, id in ipairs(DE.PROFESSION_SPELL_IDS) do
		local n
		if C_Spell and type(C_Spell.GetSpellName) == "function" then local ok, v = pcall(C_Spell.GetSpellName, id); if ok then n = v end end
		if not n and type(GetSpellInfo) == "function" then local ok, v = pcall(GetSpellInfo, id); if ok then n = v end end
		if type(n) == "string" and n ~= "" then names[n] = true end
	end
	names["Enchanting"] = true
	return names
end
-- The character's Enchanting skill, or nil when the client cannot say (then no item is held back for skill).
function DE:Skill()
	if type(GetNumSkillLines) ~= "function" or type(GetSkillLineInfo) ~= "function" then return nil end
	local ok, n = pcall(GetNumSkillLines)
	if not ok then return nil end
	local names = professionNames()
	for i = 1, (n or 0) do
		local ok2, name, header, _, rank = pcall(GetSkillLineInfo, i)
		if ok2 and not header and name and names[name] then return tonumber(rank) end
	end
	return nil
end
-- (1.6.0-beta8, Shweep) Leveling Enchanting: Automatic (the default) while Enchanting is below its current rank's cap
-- (75, 150, 225, 300: the game's own maximum when it says, else the next of those above your skill; exactly at one counts
-- as at the cap), Always, or Never. Returns whether it applies, then the skill and the cap when known.
DE.RANK_CAPS = { 75, 150, 225, 300 }
function DE:SkillInfo()
	if type(GetNumSkillLines) ~= "function" or type(GetSkillLineInfo) ~= "function" then return nil end
	local ok, n = pcall(GetNumSkillLines)
	if not ok then return nil end
	local names = professionNames()
	for i = 1, (n or 0) do
		local ok2, name, header, _, rank, _, _, maxRank = pcall(GetSkillLineInfo, i)
		if ok2 and not header and name and names[name] then return tonumber(rank), tonumber(maxRank) end
	end
	return nil
end
function DE:Leveling()
	local mode = ns.db and ns.db.deLeveling or "auto"
	local rank, cap = self:SkillInfo()
	if not cap and rank then
		for _, c in ipairs(self.RANK_CAPS) do if c >= rank then cap = c; break end end
	end
	if mode == "always" then return true, rank, cap end
	if mode == "never" or not rank or not cap then return false, rank, cap end
	return rank < cap, rank, cap
end
-- Returns whether the item can still be returned to a vendor, and a second value that is true when the
-- client could not say (a thrown call); a client without the API answers "no, known".
local function refundable(rec)
	local C = C_Container
	if not (C and type(C.GetContainerItemPurchaseInfo) == "function") then return false, false end
	local ok, money, itemCount, refundSec = pcall(C.GetContainerItemPurchaseInfo, rec.bag, rec.slot, false)
	if not ok then return false, true end
	return (tonumber(refundSec) or 0) > 0, false
end
local scanTip
local function tradeable(rec)
	if not (BIND_TRADE_TIME_REMAINING and CreateFrame and GameTooltip) then return false end
	if not scanTip then
		scanTip = CreateFrame("GameTooltip", "BagSmithDEScanTooltip", UIParent, "GameTooltipTemplate")
		scanTip:SetOwner(UIParent, "ANCHOR_NONE")
	end
	if type(scanTip.SetBagItem) ~= "function" then return false end
	scanTip:ClearLines()
	local ok = pcall(scanTip.SetBagItem, scanTip, rec.bag, rec.slot)
	if not ok then return false, true end   -- the tooltip could not be read: unknown
	local pattern = BIND_TRADE_TIME_REMAINING:gsub("%%s", ".+")
	for i = 1, scanTip:NumLines() do
		local line = _G["BagSmithDEScanTooltipTextLeft" .. i]
		local text = line and line:GetText()
		if text and text:find(pattern) then return true end
	end
	return false
end
DE.Refundable, DE.Tradeable = refundable, tradeable

-- The armed entry against the live bag and the character's marks right now: the same item in the same slot,
-- not a favorite, not in a gear set, not on the never list, still the kind the helper handles. Returns true,
-- or false and why. Anything the client cannot answer is a no.
function DE:LiveCheck(entry)
	-- (2.3.0-beta1, the plain-words pass, audit #16)
	if not entry then return false, L["no item was ready to disenchant"] end
	if entry.held then return false, L["that item is held back"] end   -- (1.11.0-beta6) a held-back row is looked at, never armed
	if not (ns.db and ns.db.deEnabled) then return false, L["the Disenchant Helper is off"] end   -- (1.5.7, C1)
	local C = C_Container
	-- (2.3.0-beta1, the plain-words pass, audit #16)
	if not (C and type(C.GetContainerItemInfo) == "function") then return false, L["the bag couldn't be read"] end
	local ok, info = pcall(C.GetContainerItemInfo, entry.bag, entry.slot)
	-- (2.3.0-beta1, the plain-words pass, audit #16)
	if not ok or type(info) ~= "table" then return false, L["the slot couldn't be read"] end
	if info.itemID ~= entry.itemID then return false, L["that slot holds a different item now"] end
	-- the same item ID is not the same item: where the client gives instances, the armed one must match the one in
	-- the slot now; a record without an instance, or a slot whose instance cannot be read, cannot be identified
	local sameInstance = false   -- (1.10.0-beta16) set once the instance in the slot is known to be the armed one
	if C_Item and C_Item.GetItemGUID and ItemLocation then
		local okG, guid = pcall(function() local loc = ItemLocation:CreateFromBagAndSlot(entry.bag, entry.slot); if loc and C_Item.DoesItemExist(loc) then return C_Item.GetItemGUID(loc) end end)
		-- (2.3.0-beta1, the plain-words pass, audit #16)
		if not okG or guid == nil then return false, L["that item couldn't be identified"] end
		if not (entry.rec and entry.rec.guid) then return false, L["that item couldn't be identified"] end
		if guid ~= entry.rec.guid then return false, L["that slot holds another copy of the item now"] end
		sameInstance = true
	end
	if info.isLocked then return false, L["that item is locked right now"] end
	-- (1.11.0-beta6) What the player set aside for this very piece with Offer Anyway (DE:OfferAnyway), read only now
	-- that the slot is known to hold the armed piece. Each reason lifts its own check below and no other.
	local over = self:OfferedWhy(entry.rec)
	-- (1.11.0-beta7, the beta6 re-audit's B6-2) An offer is honoured only for the piece PROVEN to be in the slot. With
	-- any reason set aside and no verified instance (the game's identity call missing at this moment, though it was
	-- there when the offer was made), the click is refused, whatever the item ID and link say. A piece nobody offered
	-- keeps the path it always had.
	-- (2.3.0-beta1, the plain-words pass, audit #16)
	if next(over) ~= nil and not sameInstance then return false, L["BagSmith couldn't confirm that's the item you chose with Disenchant Anyway"] end
	if self:Never()[entry.itemID] and not over.never then return false, L["that item is on your DE Exclusion List"] end
	if ns.Marks and ns.Marks:IsFavorite(entry.itemID) and not over.favorite then return false, L["that item is a favorite now"] end
	if ns.GearSets and ns.GearSets:Available() and not over["gear set"] then
		local okS, setsAt, unreadable = pcall(function() return ns.GearSets:SetsAt(entry.bag, entry.slot) end)
		-- (2.3.0-beta1, the plain-words pass, audit #16)
		if not okS or unreadable then return false, L["BagSmith couldn't check your gear sets"] end
		if setsAt and #setsAt > 0 then return false, L["that item is in a gear set now"] end
	end
	-- (2.3.0-beta1, the plain-words pass, audit #16)
	if entry.rec and not self.IsGear(entry.rec) then return false, L["that item isn't a weapon or armor"] end
	-- the same gates the list applies, against the live slot; a read that fails is unknown, and unknown is a no
	if ns.db and ns.db.deSkipRefundable ~= false then
		local live = { bag = entry.bag, slot = entry.slot }
		if not over.refundable then
			local isRefundable, unknownR = refundable(live)
			-- (2.3.0-beta1, the plain-words pass, audit #16)
			if unknownR then return false, L["BagSmith couldn't check whether that item is refundable"] end
			if isRefundable then return false, L["that item is refundable now"] end
		end
		if not over.tradeable then
			local isTradeable, unknownT = tradeable(live)
			-- (2.3.0-beta1, the plain-words pass, audit #16)
			if unknownT then return false, L["BagSmith couldn't check whether that item is tradeable"] end
			if isTradeable then return false, L["that item is still tradeable"] end
		end
	end
	-- (1.10.0-beta15, the beta14 audit's B14-1) The slot is the armed piece's (the same item, the same instance, checked
	-- above). If the game now gives it a link the list didn't have, or a different one (a slot read before its link
	-- was there; a link that changed with your level), the entry and its scanned record take the live link. The
	-- questions below, and the list's own the next time it is drawn, are then asked about one and the same key:
	-- before, a refusal here was kept under the live link while the list went on reading the old key's "clear" and
	-- armed the piece again. Only this slot's record is touched.
	if type(info.hyperlink) == "string" and info.hyperlink ~= "" and entry.link ~= info.hyperlink then
		-- (1.10.0-beta16, the beta15 audit's B15-1) A link that CHANGED is only taken as the same piece's when the
		-- instance was verified above. Where the client gives no instances, a different link under an armed piece is
		-- an unexplained replacement: refused, and the bags are read again so the list starts from what is there.
		if entry.link and not sameInstance then
			if ns.RescanSoon then ns:RescanSoon() end
			-- (2.3.0-beta1, the plain-words pass, audit #16)
			return false, L["that item's link changed, and BagSmith couldn't confirm it's the same item"]
		end
		entry.link = info.hyperlink
		if entry.rec then entry.rec.link = info.hyperlink end
		if ns.KeepLink then ns:KeepLink(entry.bag, entry.slot, entry.itemID, info.hyperlink) end
	end
	-- (1.10.0-beta8) Pawn, asked fresh, while Hold Back Pawn Upgrades is on: an upgrade, or no answer yet, is a no
	-- (2.2.0-beta1) any upgrade addon that is on, each asked fresh, named in the reason
	if ns.db.deHoldPawn and ns.Pawn and not over.pawn then
		local up, by = ns.Pawn:HeldUpgradeLink(info.hyperlink or entry.link, true)
		if up == true then return false, L["%s says that item is an upgrade"]:format(ns.Pawn:NameOf(by)) end
		if up == nil then return false, L["%s hasn't decided yet whether that item is an upgrade"]:format(ns.Pawn:NameOf(by)) end
	end
	-- (1.10.0-beta7) and the ItemTree addon's word, asked fresh (beta8: not for a piece it keeps for its dust)
	-- (1.10.0-beta13, the beta12 audit's F1) and no answer from it now refuses too, whatever it said before
	if ns.ItemTree and not over.itemtree then
		local verdict = ns.ItemTree:Verdict({ itemID = entry.itemID, link = info.hyperlink or entry.link }, true, true)
		if verdict == "hold" then return false, L["ItemTree says to keep that item"] end
		-- (2.3.0-beta1, the plain-words pass, batch 2 #21)
		if verdict == "unknown" then return false, L["ItemTree didn't answer about that item. Try again in a moment, or turn off Hold Back in the Disenchant Helper on ItemTree's card in Settings > Addon Sources"] end
	end
	return true
end
-- Why an item is in or out. Returns true, or false and a short reason.
function DE:Eligible(rec, skill)
	if not rec or rec.empty or rec.cached then return false, "not here" end
	if type(rec.bag) ~= "number" or rec.bag < 0 or rec.bag > 4 then return false, "not in your bags" end
	if not self.IsGear(rec) then return false, "not weapon or armor" end
	local q = rec.quality or 0
	if q < self.MIN_QUALITY then return false, "common" end
	-- (1.11.0-beta6) the reasons the player set aside for this very piece (DE:OfferAnyway): each lifts its own line
	-- below and no other. A piece nobody offered has none.
	local over = self:OfferedWhy(rec)
	if q >= 4 and not (ns.db and ns.db.deIncludeEpics) and not over.epic then return false, "epic" end
	if q > 4 then return false, "legendary" end
	if (rec.ilvl or 0) < 5 then return false, "no item level" end
	if self:Never()[rec.itemID] and not over.never then return false, "never" end
	if ns.Marks and rec.itemID and ns.Marks:IsFavorite(rec.itemID) and not over.favorite then return false, "favorite" end
	if rec.gearSets and not over["gear set"] then return false, "gear set" end
	-- (1.10.0-beta3, Shweep: "when you mark an item to vendor in DE Helper it stays in there, it should leave") an item
	-- you marked as junk is going to a vendor: not offered while it's marked, and back when the mark comes off
	if ns.Junk and rec.itemID and ns.Junk:Marked(rec.itemID) and not over.junk then return false, "junk" end
	if skill and self.SkillFor(rec.ilvl) > skill then return false, "skill" end
	if ns.db and ns.db.deSkipRefundable ~= false then
		if not over.refundable and refundable(rec) then return false, "refundable" end
		if not over.tradeable and tradeable(rec) then return false, "tradeable" end
	end
	-- (1.10.0-beta8) Hold Back Pawn Upgrades (off unless you turn it on): Pawn says this piece is an upgrade. What Pawn
	-- answered is kept beside the list, so the list can follow when Pawn changes its answer (DE:PawnPass).
	-- (2.2.0-beta1) any upgrade addon that is on (P:HeldUpgrade)
	if ns.db and ns.db.deHoldPawn and ns.Pawn then
		local up = ns.Pawn:HeldUpgrade(rec)
		if self.pawnSeen and rec.link then self.pawnSeen[rec.link] = (up == nil) and "?" or up end
		if up == true and not over.pawn then return false, "pawn" end
	end
	-- (1.10.0-beta7) last, so it's only asked about what would otherwise be offered: the ItemTree addon says keep it
	-- (1.10.0-beta8: unless ItemTree keeps it for its dust, which is what this Helper is for)
	-- (1.10.0-beta13, F1: on but no answer: the piece waits under "couldn't be checked")
	if ns.ItemTree and not over.itemtree then
		local verdict = ns.ItemTree:Verdict(rec, nil, true)
		if verdict == "hold" then return false, "itemtree" end
		if verdict == "unknown" then return false, "itemtreewait" end   -- (1.10.0-beta14: its own heading, which names ItemTree)
	end
	return true
end

-- Every eligible item in the bags, with its values and verdict, best disenchant first.
-- Eligible's reasons that mean "held back" (an item that would otherwise be considered), in the shared words.
DE.HELD = { never = "deExcluded", favorite = "favorite", ["gear set"] = "gearset", junk = "junk", skill = "skill", refundable = "refundable", tradeable = "tradeable", epic = "epic", itemtree = "itemtree", pawn = "pawn", itemtreewait = "itemtreewait" }
-- (1.10.0-beta8) Pawn finished a pass over its answers (Core/Pawn.lua). While Hold Back Pawn Upgrades is on, the list
-- is drawn again when Pawn's answer about one of its pieces changed: Pawn can say "not yet" the first time it's asked.
function DE:PawnPass()
	if not (ns.db and ns.db.deEnabled and ns.db.deHoldPawn and ns.Pawn and self.pawnSeen and self.frame and self.frame:IsShown()) then return end
	for link, seen in pairs(self.pawnSeen) do
		local now = ns.Pawn:HeldUpgradeLink(link)
		if ((now == nil) and "?" or now) ~= seen then self:Refresh(); return end
	end
end
------------------------------------------------------------------------
-- Held back, shown (1.11.0-beta6). Shweep, 26 Nov, with a piece ItemTree kept for a spec he doesn't play: "we need a
-- way to see what is being held back somehow to make our own decisions if we so wish to. When we can see them we
-- should see the reason still beside each... using the same width we already have ... so we can DE skip, etc if we
-- want to w/ vendor and AH data etc."
--
-- Show, beside "N held back", lists the held-back pieces under the offered ones in the same columns, the reason
-- where Rec. Action is. A held-back row can be selected and looked at; it is NEVER armed (DE:Arm, DE:LiveCheck and
-- DE:Select each refuse one). To disenchant one the player clicks Offer Anyway on it, which records, for that very
-- piece and that one reason, that the reason is set aside (DE.offered). The piece is then judged again like any
-- other: DE:Eligible and DE:LiveCheck skip only the lines whose reason was set aside, so every other gate, and the
-- whole fresh check at the click, still stands. An offer is never saved, is dropped when its piece is gone, can be
-- taken back (Hold Back), and ends when the Helper is next opened. An offer is kept by the piece's own instance
-- (its GUID), so it can never pass to another copy of the same item; on a client that gives no instances, no piece
-- can be offered at all.
--
-- How each reason may be set aside. "free": one click (an addon's advice, or a mark that only sends the piece
-- somewhere else). "ask": asked first (a protection the player set, or one that guards against a real loss).
-- Neither: it can't be (the game won't disenchant it, or it is still being checked).
------------------------------------------------------------------------
DE.HELD_INFO = {
	itemtree = { short = L["ItemTree: keep"], text = L["ItemTree says to keep"], offer = "free" },
	-- (2.2.0-beta1) named for the one upgrade addon that is on, or "Upgrade" with several (see the end of this table)
	pawn = { short = L["Pawn upgrade"], text = L["Pawn says it's an upgrade"], offer = "free" },
	junk = { short = L["Marked junk"], text = L["marked as junk, for the vendor"], offer = "free" },
	epic = { short = L["Epic"], text = L["an epic (Include Epics is off)"], offer = "ask", ask = L["is an epic"] },
	favorite = { short = L["Favorite"], text = L["a favorite"], offer = "ask", ask = L["is a favorite"] },
	["gear set"] = { short = L["Gear set"], text = L["in a gear set"], offer = "ask", ask = L["is in a gear set"] },
	never = { short = L["Excluded"], text = L["on your DE Exclusion List"], offer = "ask", ask = L["is on your DE Exclusion List"] },
	refundable = { short = L["Refundable"], text = L["still refundable"], offer = "ask", ask = L["can still be refunded"] },
	tradeable = { short = L["Tradeable"], text = L["still tradeable"], offer = "ask", ask = L["can still be traded to your group"] },
	skill = { short = L["Needs skill"], text = L["needs more Enchanting skill"], cant = L["Your Enchanting skill is too low to disenchant it."] },
	-- (2.3.0-beta1, the plain-words pass, batch 1 #2 and audit #25)
	itemtreewait = { short = L["ItemTree: wait"], text = L["waiting for ItemTree"], cant = L["Waiting to hear from ItemTree. Try again in a moment."] },
}
do
	local words = DE.HELD_INFO.pawn
	DE.HELD_INFO.pawn = setmetatable({ offer = "free" }, { __index = function(_, k)
		if k ~= "short" and k ~= "text" then return words[k] end
		local name = ns.Pawn and ns.Pawn.HoldName and ns.Pawn:HoldName()
		if k == "short" then return name and L["%s upgrade"]:format(name) or L["Upgrade"] end
		return name and L["%s says it's an upgrade"]:format(name) or L["an upgrade addon says it's an upgrade"]
	end })
end
DE.ARM_HOLD = 0.5   -- (1.11.0-beta8) seconds the Disenchant button stays dead after Disenchant Anyway put a piece in the list
-- (2.3.0-beta1, the plain-words pass, batch 1 #1)
DE.HELD_TIP, DE.HELD_TIP_SUB = L["Held-back items"], L["Why each one is held back, and what it's worth at a vendor, at the auction house and as materials. Click to show or hide them."]
DE.HELD_ORDER = { "itemtree", "pawn", "junk", "epic", "favorite", "gear set", "never", "refundable", "tradeable", "skill", "itemtreewait" }
local NO_OFFER = {}
-- The reasons set aside for this very piece: a table of reason = true, empty for a piece nobody offered (and for
-- any piece without an instance). DE.offered is keyed by instance and keeps the item ID beside it.
function DE:OfferedWhy(rec)
	local o = rec and rec.guid and self.offered and self.offered[rec.guid]
	if not o or o.itemID == nil or o.itemID ~= rec.itemID then return NO_OFFER end
	return o.why
end
-- Those reasons in a fixed order, as their short words: "ItemTree: keep", or nil.
function DE:OfferedText(rec)
	local over, parts = self:OfferedWhy(rec), {}
	for _, why in ipairs(self.HELD_ORDER) do if over[why] then parts[#parts + 1] = self.HELD_INFO[why].short end end
	return #parts > 0 and table.concat(parts, ", ") or nil
end
-- Can this held-back row be offered? "free" or "ask"; or false and why not.
function DE:CanOffer(e)
	local info = e and e.held and self.HELD_INFO[e.held]
	if not info then return false end
	if (e.quality or 0) > 4 then return false, L["A legendary item is never offered."] end
	if not info.offer then return false, info.cant end
	-- (2.3.0-beta1, the plain-words pass, batch 1 #3 and audit #11)
	if not (e.rec and e.rec.guid) then return false, L["The game can't tell copies of this item apart, so Disenchant Anyway can't pick out just this one."] end
	return info.offer
end
-- The held-back row for the same piece and the same reason as this one, in the list as it stands now.
function DE:HeldNow(e)
	if not (e and e.rec) then return nil end
	for _, h in ipairs(self.heldEntries or {}) do
		if h.rec.guid == e.rec.guid and h.bag == e.bag and h.slot == e.slot and h.itemID == e.itemID and h.held == e.held then return h end
	end
end
-- (1.11.0-beta7, the beta6 re-audit's B6-1: "Offer Anyway confirmation survives leaving its context") A question
-- belongs to the moment it was asked. It carries a token; anything that changes what the Helper is showing (closed,
-- soft-closed in combat, opened, Results, the held-back rows hidden, another row picked, Skip, Hold Back, combat,
-- the Helper turned off, the row gone from the list) drops it: the token moves on, and the question's box is taken
-- down if it is still showing OURS (the box is shared with every other question BagSmith asks). The answer itself
-- checks the token and the moment again, so a Yes from a box that somehow stayed up does nothing.
function DE:DropQuestion()
	self.askToken = (self.askToken or 0) + 1
	local fn = self.askFn
	self.askFn, self.asked = nil, nil
	local pop = ns.Popups and ns.Popups.confirm
	if fn and pop and pop.IsShown and pop:IsShown() and pop.onYes == fn then pop:Hide() end
end
-- Offer Anyway: this piece's reason is set aside, and the list is judged again. Nothing is disenchanted here, and
-- nothing is armed that the fresh look doesn't pass. sure: the question for an "ask" reason was answered yes.
function DE:OfferAnyway(e, sure)
	if InCombatLockdown() then return false end
	if not self:IsOpen() or self.view == "results" then return false end   -- (1.11.0-beta7, B6-1) only from the open list
	e = self:HeldNow(e or self.viewing)   -- the row as the list has it now (a question may have sat a while)
	local how = self:CanOffer(e)
	if not how then return false end
	if how == "ask" and not sure then
		self:DropQuestion()   -- an earlier question of ours goes first
		local token = self.askToken
		local answer
		answer = function()
			-- the answer counts only where it was asked: this question still standing, and the panel still on that
			-- very row (DE:OfferAnyway itself refuses unless the Helper is open on its list, out of combat)
			if DE.askToken ~= token or DE.askFn ~= answer then return end
			local asked = DE.asked
			DE.askFn, DE.asked = nil, nil
			local now = DE:HeldNow(asked)
			if not (now and DE.viewing == now) then return end
			DE:OfferAnyway(now, true)
		end
		self.askFn, self.asked = answer, e
		-- (2.3.0-beta1, the plain-words pass, batch 1 #4)
		ns.Confirm(self.frame and self.frame.offer, L["%s %s.\nDisenchant this one anyway? Nothing happens until you click Disenchant."]:format(e.name or L["This item"], self.HELD_INFO[e.held].ask), answer)
		return false
	end
	local key = e.rec.guid   -- (DE:CanOffer has made sure there is one)
	self.offered = self.offered or {}
	local o = self.offered[key]
	if not o or o.itemID ~= e.itemID then o = { itemID = e.itemID, why = {} }; self.offered[key] = o end
	o.why[e.held] = true
	ns:Debug("Disenchant Helper: %s offered by you (%s set aside)", tostring(e.name), e.held)
	self.wantPiece = e   -- the panel stays on this piece: armed if nothing else holds it, still held back if something does
	-- (1.11.0-beta8) the Disenchant button takes Disenchant Anyway's place and stays dead for a moment (DE:Arm)
	if (self.ARM_HOLD or 0) > 0 then
		local till = GetTime() + self.ARM_HOLD
		self.armHoldUntil = till
		C_Timer.After(self.ARM_HOLD + 0.05, function()
			if DE.armHoldUntil ~= till then return end
			DE.armHoldUntil = nil
			if DE:IsOpen() and not InCombatLockdown() then DE:Refresh() end
		end)
	end
	self:Refresh()
	-- (2.5.0-beta24, Shweep on beta23: "I could get to the Disenchant Anyway button but pressing it did nothing") with a
	-- controller, the choice moves onto the Disenchant button now in that place (live DE.ARM_HOLD seconds later, as for
	-- the mouse)
	local C = ns.Controller
	if C and C.enabled and C.TargetIn and self.frame and self.button and self.button:IsShown() then C:TargetIn(self.frame, self.button) end
	return true
end
-- Hold Back: the offer on this piece is taken back, all of it.
function DE:TakeBack(e)
	if InCombatLockdown() then return false end
	self:DropQuestion()
	e = e or self.current
	if not (e and e.rec and e.rec.guid and self.offered and self.offered[e.rec.guid]) then return false end
	self.offered[e.rec.guid] = nil
	self.wantPiece = e
	self:Refresh()
	return true
end
-- Show or hide the held-back rows.
function DE:ShowHeld(on)
	if InCombatLockdown() then return false end
	self:DropQuestion()
	self.showHeld = on and true or false
	if not self.showHeld then self.viewing = nil end
	if self.frame and self.frame:IsShown() then self:Refresh() end
	return true
end
function DE:Entries()
	local out, held = {}, {}
	self.pawnSeen = {}
	local skill = self:Skill()
	local items = ns.items or {}
	self.held = ns.Why:New()
	local function entry(rec)
		local e = { rec = rec, bag = rec.bag, slot = rec.slot, itemID = rec.itemID, name = rec.name, link = rec.link, quality = rec.quality, ilvl = rec.ilvl }
		e.vendor = (rec.sellPrice or 0) * (rec.count or 1)
		-- (1.6.0-beta11, Shweep) a soulbound item can't be sold at the AH: no AH price, so only Disenchant or Vendor
		e.bound = rec.isBound and true or nil
		if ns.AH and ns.AH:Available() and not e.bound then e.ah = ns.AH:Price(rec) end
		local mats, why, missing, basis, n = self:MatsValue(rec)
		e.mats, e.matsWhy, e.missing, e.basis, e.n = mats, why, missing, basis, n
		e.verdict = self:Verdict(e)
		return e
	end
	local here = {}   -- (1.11.0-beta6) the pieces in the bags this pass, by instance
	for _, rec in ipairs(items) do
		if rec.itemID and rec.guid then here[rec.guid] = rec.itemID end
		if not (self.skipped and self.skipped[rec.guid or (rec.bag .. ":" .. rec.slot)]) then
			local ok, why = self:Eligible(rec, skill)
			if not ok and self.HELD[why] then
				ns.Why:Add(self.held, self.HELD[why], rec.name)
				-- (1.11.0-beta6) the held-back rows, built only while they are shown
				if self.showHeld then local e = entry(rec); e.held = why; held[#held + 1] = e end
			end
			if ok then
				local e = entry(rec)
				e.offered = self:OfferedText(rec)   -- (1.11.0-beta6) in the list because the player offered it
				out[#out + 1] = e
			end
		end
	end
	-- (1.11.0-beta6) an offer goes with its piece: once the piece isn't in the bags it is forgotten, so nothing that
	-- later takes its place inherits it
	for key, o in pairs(self.offered or {}) do if here[key] ~= o.itemID then self.offered[key] = nil end end
	local order = { de = 1, unknown = 2, call = 3, ah = 4, vendor = 5 }
	table.sort(out, function(a, b)
		if order[a.verdict] ~= order[b.verdict] then return order[a.verdict] < order[b.verdict] end
		return (a.mats or 0) > (b.mats or 0)
	end)
	local rank = {}
	for i, why in ipairs(self.HELD_ORDER) do rank[why] = i end
	table.sort(held, function(a, b)
		if (rank[a.held] or 99) ~= (rank[b.held] or 99) then return (rank[a.held] or 99) < (rank[b.held] or 99) end
		if (a.name or "") ~= (b.name or "") then return (a.name or "") < (b.name or "") end
		if a.bag ~= b.bag then return a.bag < b.bag end
		return a.slot < b.slot
	end)
	self.heldEntries = held
	return out
end

------------------------------------------------------------------------
-- The secure button and the cast
------------------------------------------------------------------------
-- Built once, inside the window's item panel (so the skins dress it with its neighbors); the keybinding's
-- CLICK target exists from the first time the helper is opened.
function DE:Button(parent)
	if self.button then return self.button end
	local b = ns.TextButton(parent or self:Frame().cur, L["Disenchant"], 140, nil, "SecureActionButtonTemplate, SecureHandlerStateTemplate", "BagSmithDisenchantButton")
	b:SetHeight(24)
	b.tip = L["Disenchant this item"]
	if b.RegisterForClicks then b:RegisterForClicks("AnyUp", "AnyDown") end
	-- (1.5.3) By the spell's ID, which the game understands in every language. It was the name, from GetSpellInfo
	-- or else the English "Disenchant"; this client has no GetSpellInfo, so a game in any other language was asked
	-- for a spell it doesn't know by that name, and the button silently did nothing (a player's report).
	b:SetAttribute("spell", self.SPELL_ID)
	-- In combat the button does nothing, by the game's own state driver. (1.4.0-beta6, the beta5 audit's P1: the
	-- states were "1" and "0", which the game's driver hands over as numbers, so the old check for the text "1" never
	-- matched and combat armed the button.) The states are words now, and the snippet only ever disarms: anything but
	-- "open" clears the action and its target. Re-arming happens only from the helper's own refresh once combat ends,
	-- so no stale target comes back. If the driver can't be registered, the button never arms (DE:Arm checks).
	DE.combatGuard = false
	if b.SetAttribute and RegisterStateDriver then
		-- (1.5.6) and it hides the button in combat (a secure snippet may; addon code may not), so a helper closed in combat
		-- as far as the player can tell leaves nothing clickable behind; after combat it shows again if it was shown
		b:SetAttribute("_onstate-bscombat", [[ if newstate ~= "open" then self:SetAttribute("type", nil); self:SetAttribute("target-bag", nil); self:SetAttribute("target-slot", nil); self:SetAttribute("target-item", nil); if not self:GetAttribute("bs-locked") then self:SetAttribute("bs-locked", true); self:SetAttribute("bs-wasShown", self:IsShown() and true or false) end; self:Hide() elseif self:GetAttribute("bs-locked") then self:SetAttribute("bs-locked", nil); if self:GetAttribute("bs-wasShown") then self:Show() end end ]])
		DE.combatGuard = pcall(RegisterStateDriver, b, "bscombat", "[combat] lock; open") and true or false
	end
	-- Before the click commits: the slot must still hold the armed item, and it must still be eligible by what the
	-- game and the character's marks say right now. If not, the click is disarmed (attributes may change out of
	-- combat) and the list refreshed. Fail closed: a check that cannot be made disarms too.
	b:SetScript("PreClick", function()
		if InCombatLockdown and InCombatLockdown() then return end   -- attributes are frozen; the state driver blanked the button
		local okNow, why = DE:LiveCheck(DE.current)
		if not okNow then
			-- disarm this click; the list is re-judged on the next frame, never inside the click (re-arming here would
			-- hand this very click to another item)
			b:SetAttribute("type", nil)
			DE.current = nil
			DE.lastDisarm = why
			-- (2.3.0-beta1, the plain-words pass, batch 2 #21 and audit #16)
			ns:Print(L["Disenchant Helper: %s. The list has updated."], why or L["that item changed"])
			DE.castingEntry = nil
			local f = C_Timer and C_Timer.After or function(_, fn) fn() end
			f(0, function() if DE.frame and DE.frame:IsShown() then DE:Refresh() end end)
			return
		end
		if ns.MarkAction then ns.MarkAction("disenchant") end
		DE.castingEntry = DE.current
		-- (2.5.0-beta29) the gamepad on this window as the disenchant starts: handed back once its loot window closes
		local C = ns.Controller
		DE.ctlReturn = (C and C.WindowHasGamepad and C:WindowHasGamepad(DE.frame)) and true or nil
	end)
	b:SetScript("PostClick", function() if DE.lastDisarm then DE.lastDisarm = nil end end)
	self.button = b
	return b
end
-- Arm the button for an entry (out of combat only); nil disarms it.
function DE:Arm(entry)
	local b = self:Button()
	if not (ns.db and ns.db.deEnabled) then entry = nil end   -- (1.5.7, C1) never armed while the helper is off
	if entry and entry.held then entry = nil end   -- (1.11.0-beta6) a held-back row is never armed
	if InCombatLockdown and InCombatLockdown() then self.armPending = entry; return false end
	self.armPending = nil
	-- no combat guard, no arming: without it a click in combat would skip the checks (fail closed, 1.4.0-beta6)
	if entry and not self.combatGuard then
		if not self.warnedGuard then
			self.warnedGuard = true
			-- (2.3.0-beta1, the plain-words pass, batch 2 #22 and audit #1)
			ns:Print(L["Disenchant Helper: the game wouldn't let BagSmith protect the Disenchant button in combat, so the Disenchant button stays off."])
		end
		entry = nil
	end
	-- (1.11.0-beta8) just after Disenchant Anyway: the piece is in the panel, and the button, which has taken that
	-- button's place, is not live yet (the hold's own timer draws the list again when it is over)
	local held = entry and self.armHoldUntil and GetTime() < self.armHoldUntil
	if entry and not held then
		b:SetAttribute("type", "spell")
		b:SetAttribute("target-bag", entry.bag)
		b:SetAttribute("target-slot", entry.slot)
		b:SetAttribute("target-item", ("%d %d"):format(entry.bag, entry.slot))
		b:Enable(); b:Show(); if b.SetActive then b:SetActive(false) end
	else
		b:SetAttribute("type", nil)
		b:SetAttribute("target-bag", nil); b:SetAttribute("target-slot", nil); b:SetAttribute("target-item", nil)
		b:Disable(); if b.SetActive then b:SetActive(false) end
	end
	self.current = entry
	return true
end

-- Events around a cast: success records the loot, the loot window closing refreshes the list.
-- A cast succeeded: count it under its bracket now; the materials follow by loot chat (or the loot window)
-- within the next few seconds. Nothing waits on them: the item leaving its slot moves the list on.
function DE:OnSpellSucceeded(unit, spellID)
	if unit ~= "player" or tonumber(spellID) ~= self.SPELL_ID then return end
	self:DirectResolve()   -- (2.7.0-beta6) a cast that didn't start from the Helper's button: its piece, if it is known
	local e = self.castingEntry
	if not e then return end
	self:CountCast(e)
end
-- (2.7.0-beta7) The counting itself, as it always was. at: when the cast succeeded, for a cast whose piece is only
-- known once its loot shows (DE:DirectFromLoot); nil: now.
function DE:CountCast(e, at)
	local key = select(4, self:Expected(e.rec))
	self:Record(key, {})
	-- the materials this bracket can produce: anything else arriving in the window is not the cast's
	local allowed = {}
	local shipped = self:Expectation(e.rec)
	for _, m in ipairs(shipped or {}) do allowed[m[1]] = true end
	self.castOpen = { key = key, entry = e, at = at or GetTime(), allowed = next(allowed) and allowed or nil }
	self.castingEntry = nil
	self.done = (self.done or 0) + 1
	self.session = self.session or { done = 0, mats = {} }
	self.session.done = self.session.done + 1
	self:NoteDisenchanted(e, self.castOpen)   -- (1.11.0-beta3) the Results view's records
	ns:Debug("Disenchant Helper: cast succeeded on %s; its loot is followed for %d seconds", tostring(e.name), self.LOOT_WINDOW)
end
-- The loot window, for players with auto-loot off: its slots are the same materials, tallied once per cast.
-- (1.8.0) A window shown to be the cast's own counts whatever it holds, and a material the table doesn't list is learned.
-- Shown, not assumed: every slot's source is the disenchanted item (GetLootSourceInfo answers "Item-..."; Shweep's tests
-- on Forever, 15 Nov, with auto-loot on and off: a disenchant's window says "Item-...", a creature's "Creature-..." with a
-- coin slot), it isn't fishing loot, and it holds no weapon or armor (a disenchant gives none). A source that can't be
-- read isn't the item's. Any other window counts only what the loot chat would (DE:Attributable) and teaches nothing.
local function fishing()
	if type(IsFishingLoot) ~= "function" then return false end
	local ok, v = pcall(IsFishingLoot)
	return ok and v == true
end
-- (1.8.0-beta16, the beta15 audit's A1) Every source the game lists for the slot (GetLootSourceInfo returns pairs:
-- guid, quantity, guid, quantity, ...) must be an item; one creature or object among them and the slot isn't the cast's.
-- (1.8.0-beta17, Shweep's /bs debug on Forever: "loot slot 1's source is the disenchanted item (Item-6796-0-40000000
-- 257B6C17; item Item-6796-0-40000000257B6C17)") The loot source is the item's own GUID, so it's required: when the cast
-- knows its item's GUID, every source must be exactly that item. Without one (a client that gives none), every source
-- must still be an item.
local function sourcesOf(i)
	local ok, list = pcall(function() return { GetLootSourceInfo(i) } end)
	if not ok or type(list) ~= "table" then return nil end
	local out = {}
	for k = 1, #list, 2 do out[#out + 1] = list[k] end
	return out
end
DE.SourcesOf = sourcesOf
local function slotIsCast(i, id)
	if type(GetLootSourceInfo) ~= "function" then return false end
	local sources = sourcesOf(i)
	if not (sources and #sources > 0) then return false end
	for _, guid in ipairs(sources) do
		if not (type(guid) == "string" and guid:find("^Item%-")) then return false end
	end
	local c = DE.castOpen
	local own = c and c.entry and c.entry.rec and c.entry.rec.guid
	if own and ns.db and ns.db.debug then
		ns:Debug("Disenchant Helper: loot slot %d's source %s the disenchanted item (%s; item %s)", i, sources[1] == own and "is" or "is NOT", tostring(sources[1]), tostring(own))
	end
	if type(own) == "string" and own ~= "" then
		for _, guid in ipairs(sources) do if guid ~= own then return false end end
	end
	if id then
		local classID = classOf(id)
		if classID and DE.IsGear({ classID = classID }) then return false end
	end
	return true
end
DE.SlotIsCast = slotIsCast
function DE:OnLootOpened()
	-- (2.7.0-beta7) a cast outside the Helper whose piece isn't known yet: its loot says which piece it came from
	if not self.castOpen and self.directWait then self:DirectFromLoot() end
	local c = self.castOpen
	if not c or (GetTime() - c.at) > self.LOOT_WINDOW then return end
	local n = (GetNumLootItems and GetNumLootItems()) or 0
	local sums = {}   -- a material in two slots is one count
	local castOwn = n > 0 and not fishing()
	-- (1.11.0-beta8, B7-1) A window whose source can be READ and is not the disenchanted item (a creature, a chest,
	-- another item) is somebody else's loot: nothing in it is the cast's. Until now it was treated like a window
	-- whose source couldn't be read at all, and its materials were counted if the bracket could give them.
	local foreign = false
	local own = c.entry and c.entry.rec and c.entry.rec.guid
	for i = 1, n do
		local link = GetLootSlotLink and GetLootSlotLink(i)
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
		local qty
		if GetLootSlotInfo then local _, _, q = GetLootSlotInfo(i); qty = q end
		if id then sums[id] = (sums[id] or 0) + (tonumber(qty) or 1) end
		if castOwn and not slotIsCast(i, id) then castOwn = false end
		if type(GetLootSourceInfo) == "function" then
			for _, guid in ipairs(sourcesOf(i) or {}) do
				if type(guid) == "string" and guid ~= "" and (not guid:find("^Item%-") or (type(own) == "string" and own ~= "" and guid ~= own)) then foreign = true end
			end
		end
	end
	if foreign then
		ns:Debug("Disenchant Helper: loot window at +%.1fs: not the disenchanted item's, ignored", GetTime() - c.at)
		return
	end
	if castOwn then c.ownWindow = true end
	ns:Debug("Disenchant Helper: loot window at +%.1fs: %s", GetTime() - c.at, castOwn and "the cast's own" or "its source can't be read")
	for id, total in pairs(sums) do
		if castOwn then self:Tally(c, id, total, "window", true)
		elseif self:IsMaterial(id) and self:Attributable(c, id) then self:Tally(c, id, total, "window", false) end
	end
end
-- The loot window closing ends the cast's attribution: nothing after it is the cast's.
-- (2.5.0-beta30) With a gamepad, the Helper's main stop: Disenchant Anyway where it lies over the Disenchant button (a
-- held-back piece in the panel), else the Disenchant button while a piece is in the panel; nil when none is (All done).
-- Where the gamepad goes back to after a disenchant (DE:OnLootClosed), and where Up from the list's top row goes.
function DE:GamepadStop()
	local f = self.frame
	if not (f and f.cur and f.cur:IsShown()) then return nil end
	if f.offer and f.offer:IsShown() then return f.offer end
	local b = self.button
	if b and b:IsShown() then return b end
	return nil
end
function DE:OnLootClosed()
	self:CloseCast("loot closed")
	if self.frame and self.frame:IsShown() then self:Refresh() end
	-- (2.5.0-beta29, Shweep on beta28: "after a disenchant you lose focus of the DE helper") the loot window gave the
	-- gamepad back to the player: the Helper takes it back, on the next item (and once more a moment later, as the
	-- Loot Helper does, in case the game was still settling)
	if self.ctlReturn then
		self.ctlReturn = nil
		local C, f = ns.Controller, self.frame
		if C and C.ReturnFocus and f and f:IsShown() then
			-- (2.5.0-beta30) back on the Disenchant button for the next item (DE:GamepadStop)
			local stop = function() return DE:GamepadStop() end
			C_Timer.After(0, function() C:ReturnFocus(f, stop) end)
			C_Timer.After(0.25, function() C:ReturnFocus(f, stop) end)
		end
	end
end
function DE:OnCastFailed(unit, spellID)
	if unit ~= "player" or tonumber(spellID) ~= self.SPELL_ID then return end
	self.ctlReturn = nil   -- (2.5.0-beta29) no loot window coming
	self.castingEntry = nil
	self.direct = nil      -- (2.7.0-beta6)
	if self.frame and self.frame:IsShown() then self:Refresh() end
end

------------------------------------------------------------------------
-- A disenchant cast outside the Helper's own button (2.7.0-beta6)
------------------------------------------------------------------------
-- (Shweep: "if you DE an item directly do we still record it for DE helper? Gamepad or otherwise?"; told no, and asked
-- whether it should: "yes count direct disenchants too") Until now a cast counted only when it started from the
-- Helper's Disenchant button, where BagSmith knew the piece. A cast started any other way (the spellbook or a bar
-- button and then the piece, the item menu's Disenchant with a gamepad, a macro, another addon's button) counts now
-- too, in the learned results, the session and Results, once BagSmith is sure which piece it is on:
--   the lock  the game locks the piece a cast is on for as long as the cast lasts (the item's isLocked; its event
--             ITEM_LOCK_CHANGED). When a Disenchant cast is sent or starts, the one piece of gear in your bags that is
--             locked is the cast's; a lock that arrives a moment after the start counts as well.
--   the name  failing that, the name the game gives for the cast's target (UNIT_SPELLCAST_SENT), when gear of one
--             kind only in your bags has that name. With several copies, which one isn't known, so the loot window's
--             own word on its source is not held against the cast.
--   the loot  (2.7.0-beta7, Shweep on beta6 in the game: "DE results tho don't seem to be capturing DE's done outside
--             the helper": this game neither locks the piece nor names it) failing both, the cast waits for its own
--             loot, which says which item it came from: every slot's source is the disenchanted piece's own ID
--             (GetLootSourceInfo: "Item-...", the very ID the bags gave that piece; Shweep's /bs debug on Forever,
--             1.8.0-beta17, for the Helper's own casts, with auto loot on and off). The gear in the bags is noted by
--             that ID as the cast is sent, starts and succeeds, so the piece is known though it is gone by then, and
--             the cast is counted from the moment it succeeded, its loot with it.
--   the gap   on a client that gives no source for loot: the one noted piece that has left its slot, when the loot
--             is a disenchant's by its look (enchanting materials only).
--   sure or nothing: none of these, or two pieces locked or gone, and the cast is not counted, as before. A result
--             filed under the wrong piece would spoil the Helper's estimates for good.
-- A cast from the Helper's own button is the Helper's as ever. If the piece that is locked is not the one its button
-- holds (a press earlier whose cast never began), the locked piece is the cast's.
-- Only while the Helper is on (Settings), and only gear in your own bags. Nothing is cast, hooked or changed for
-- this: three more of the game's events are listened to (the cast sent, the cast started, an item's lock changed).
-- /bs debug says, for each such cast, how its piece was told or that it couldn't be.
DE.DIRECT_QUALITY = { [2] = true, [3] = true, [4] = true }
DE.DIRECT_FOR = 15   -- seconds a cast that was sent is waited for (a disenchant takes a few)
function DE:DirectOn() return (ns.db and ns.db.deEnabled) and true or false end
-- gear a disenchant could be on: a weapon or a piece of armor in your own bags, uncommon to epic
function DE:DirectCandidate(rec)
	if type(rec) ~= "table" or rec.empty or not (rec.itemID and rec.bag and rec.slot) then return false end
	if type(rec.bag) ~= "number" or rec.bag < 0 or rec.bag > (NUM_BAG_SLOTS or 4) then return false end
	return (DE.DIRECT_QUALITY[rec.quality or 0] and (rec.classID == 2 or rec.classID == 4)) and true or false
end
local function lockedNow(rec)
	local get = C_Container and C_Container.GetContainerItemInfo
	if type(get) ~= "function" then return false end
	local ok, info = pcall(get, rec.bag, rec.slot)
	return (ok and type(info) == "table" and info.isLocked == true and info.itemID == rec.itemID) and true or false
end
-- The one piece of gear in your bags the game has locked now; nil (and how many) when none or more than one is
function DE:LockedPiece()
	local found, n = nil, 0
	for _, rec in ipairs(ns.items or {}) do
		if self:DirectCandidate(rec) and lockedNow(rec) then found, n = rec, n + 1 end
	end
	if n == 1 then return found, 1 end
	return nil, n
end
-- Gear in your bags by the name the game gave for the cast's target: one kind only, or nil
function DE:NamedPiece(name)
	if type(name) ~= "string" or name == "" then return nil end
	local found, n = nil, 0
	for _, rec in ipairs(ns.items or {}) do
		if self:DirectCandidate(rec) and rec.name == name then
			if found and rec.itemID ~= found.itemID then return nil end   -- two kinds under one name: not sure
			found, n = found or rec, n + 1
		end
	end
	if not found then return nil end
	if n > 1 then
		-- several copies: which one isn't known, so its own instance isn't claimed
		local copy = {}
		for k, v in pairs(found) do copy[k] = v end
		copy.guid = nil
		return copy
	end
	return found
end
-- What the Helper keeps of a piece for a cast (as its list's entries have it); how: "lock" or "name"
function DE:DirectEntry(rec, how)
	local e = { rec = rec, bag = rec.bag, slot = rec.slot, itemID = rec.itemID, name = rec.name, link = rec.link, quality = rec.quality, ilvl = rec.ilvl, direct = how }
	e.vendor = (rec.sellPrice or 0) * (rec.count or 1)
	e.bound = rec.isBound and true or nil
	if ns.AH and ns.AH:Available() and not e.bound then e.ah = ns.AH:Price(rec) end
	return e
end
-- A Disenchant cast is on its way: which piece it is on is looked for from here until it ends
function DE:OnCastSent(unit, target, spellID)
	if unit ~= "player" or tonumber(spellID) ~= self.SPELL_ID or not self:DirectOn() then return end
	-- the target's name only as plain text (the game may hand over a value an addon can't read)
	local secret = rawget(_G, "issecretvalue")
	local plain = type(target) == "string" and not (type(secret) == "function" and secret(target))
	self.direct = { target = plain and target or nil, at = GetTime() }
	self.directWait = nil   -- (2.7.0-beta7) a new cast: an earlier one still waiting for its loot waits no more
	self:DirectSnap(self.direct)
	self:DirectLook()
end
function DE:OnCastStart(unit, spellID)
	if unit ~= "player" or tonumber(spellID) ~= self.SPELL_ID or not self:DirectOn() then return end
	self.direct = self.direct or { at = GetTime() }
	self:DirectSnap(self.direct)
	self:DirectLook()
end
-- (2.7.0-beta7) The gear in your bags now, noted by each piece's own ID (a copy: the bags' own record is reused once
-- the piece is gone). Added to what was noted before for this cast.
function DE:DirectSnap(d)
	d.snap = d.snap or {}
	for _, rec in ipairs(ns.items or {}) do
		if self:DirectCandidate(rec) then
			local key = rec.guid or (rec.bag .. ":" .. rec.slot)
			if not d.snap[key] then
				local copy = {}
				for k, v in pairs(rec) do copy[k] = v end
				d.snap[key] = copy
			end
		end
	end
	return d.snap
end
-- The locked piece, once: taken the first time exactly one is locked
function DE:DirectLook()
	local d = self.direct
	if not d or d.entry then return end
	local rec = self:LockedPiece()
	if rec then d.entry = self:DirectEntry(rec, "lock") end
end
function DE:OnLockChanged()
	if self.direct and not self.direct.entry then self:DirectLook() end
end
-- The cast succeeded: the piece it was on becomes the cast's entry, unless the Helper's own button already has it
function DE:DirectResolve()
	local d = self.direct
	self.direct = nil
	self.directWait = nil
	if d and (GetTime() - (d.at or 0)) > DE.DIRECT_FOR then d = nil end   -- a cast sent long ago is not this one
	local held = self.castingEntry
	if d and d.entry then
		if held and held.bag == d.entry.bag and held.slot == d.entry.slot then return end   -- the Helper's own button, on that very piece
		self.castingEntry = d.entry
		ns:Debug("Disenchant Helper: a disenchant cast outside the Helper is counted: %s (the piece the cast locked)", tostring(d.entry.name))
		return
	end
	if held then return end   -- the Helper's own button, and no lock was seen: as before
	if not self:DirectOn() then return end
	local rec = d and self:NamedPiece(d.target) or nil
	if rec then
		self.castingEntry = self:DirectEntry(rec, "name")
		ns:Debug("Disenchant Helper: a disenchant cast outside the Helper is counted: %s (by the name of the cast's target)", tostring(rec.name))
		return
	end
	-- (2.7.0-beta7) neither a lock nor a name: the cast waits for its own loot, which says which piece it came from.
	-- The gear is noted once more now (a client that sent no word of the cast's start has it noted here at least).
	d = d or { at = GetTime() }
	local snap = self:DirectSnap(d)
	if next(snap) then
		self.directWait = { snap = snap, at = GetTime() }
		ns:Debug("Disenchant Helper: a disenchant cast outside the Helper: no lock and no name to go by, so its loot will say which piece it was (waited for %d seconds)", self.LOOT_WINDOW)
	else
		ns:Debug("Disenchant Helper: a disenchant cast outside the Helper is not counted: no gear was seen in your bags for it")
	end
end
-- (2.7.0-beta7) The loot showing for a cast that is waiting for its piece. Every slot's source one and the same item,
-- and that item one of the pieces noted: it is the cast's, counted from the moment the cast succeeded (DE:OnLootOpened
-- then reads this very window as the cast's own). Loot from anything else (a creature, a chest, another item) is not
-- the cast's, and the wait goes on until its time is up. True when the cast was counted.
function DE:DirectFromLoot()
	local w = self.directWait
	if not w then return false end
	if (GetTime() - w.at) > self.LOOT_WINDOW then
		self.directWait = nil
		ns:Debug("Disenchant Helper: a disenchant cast outside the Helper is not counted: its loot didn't show in time")
		return false
	end
	local n = (GetNumLootItems and GetNumLootItems()) or 0
	if n <= 0 or fishing() then return false end
	local guid
	if type(GetLootSourceInfo) == "function" then
		for i = 1, n do
			for _, g in ipairs(sourcesOf(i) or {}) do
				if type(g) ~= "string" or not g:find("^Item%-") then return false end   -- a creature's, a chest's
				if guid and g ~= guid then return false end                              -- more than one source
				guid = g
			end
		end
	end
	local rec, how = nil, "loot"
	if guid then
		rec = w.snap[guid]
	else
		-- no source to be read on this client: the one noted piece that has left its slot, if the loot looks a disenchant's
		local mats = true
		for i = 1, n do
			local link = GetLootSlotLink and GetLootSlotLink(i)
			local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
			if not (id and (self:IsMaterial(id) or self.EnchantingReagent(id))) then mats = false end
		end
		if mats then rec, how = self:GonePiece(w.snap), "gone" end
	end
	if not rec then return false end
	self.directWait = nil
	local e = self:DirectEntry(rec, how)
	ns:Debug("Disenchant Helper: a disenchant cast outside the Helper is counted: %s (%s)", tostring(e.name),
		how == "loot" and "its loot says it came from that piece" or "the one piece that left its slot")
	self:CountCast(e, w.at)
	return true
end
-- Of the pieces noted, the one that is no longer in its slot; nil when none or more than one is
function DE:GonePiece(snap)
	local get = C_Container and C_Container.GetContainerItemInfo
	if type(get) ~= "function" then return nil end
	local found, n = nil, 0
	for _, rec in pairs(snap) do
		local ok, info = pcall(get, rec.bag, rec.slot)
		if ok and not (type(info) == "table" and info.itemID == rec.itemID) then found, n = rec, n + 1 end
	end
	if n == 1 then return found end
	return nil
end

------------------------------------------------------------------------
-- The window
------------------------------------------------------------------------
local W, ROW = DE.W, 22
local RESULT_ROW = 16   -- (1.11.0-beta3) a line of the Results view
local RESULT_STRIPE = 0.035   -- (1.11.0-beta4) its banding, the strength the Settings lists use
-- Re-anchors a frame to the screen at the spot it occupies now (its corner, in screen coordinates).
function DE.ToScreen(f)
	if not (f and f.GetLeft and f.GetTop) then return end
	local left, top = f:GetLeft(), f:GetTop()
	if not (left and top) then return end
	local w, h = f:GetWidth(), f:GetHeight()
	-- the frame's edges are in its own scale; the anchor to UIParent is in UIParent's (equal unless the frame is scaled)
	local fs, us = f.GetEffectiveScale and f:GetEffectiveScale() or 1, UIParent.GetEffectiveScale and UIParent:GetEffectiveScale() or 1
	if fs ~= us and us > 0 then local k = fs / us; left, top = left * k, top * k end
	f:ClearAllPoints(); f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top); f:SetSize(w, h)
end
-- Column layout from the window's width: the item name takes what the money columns leave.
local COLS = { { "", 0, 14 }, { L["Item"], 18, nil }, { L["Vendor"], nil, 104 }, { "AH", nil, 104 }, { L["Mats (DE est.)"], nil, 110 }, { L["Rec. Action"], nil, 86 } }
function DE:Columns(width)
	local inner = width - 44
	local fixed = 14 + 104 + 104 + 110 + 86 + (#COLS - 1) * 6   -- the fixed columns and the gaps between all six
	local nameW = math.max(120, inner - fixed)
	local out, x = {}, 0
	for i, c in ipairs(COLS) do
		local w = c[3] or nameW
		out[i] = { c[1], x, w }
		x = x + w + 6
	end
	return out
end
function DE:Frame()
	local f = self.frame
	if f then return f end
	f = CreateFrame("Frame", "BagSmithDisenchant", UIParent, "BackdropTemplate")
	f:SetSize(W, 440); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true)
	-- (1.5.6) The secure Disenchant button inside makes this window protected (Shweep, in game: IsProtected), and in combat
	-- the game won't let an addon hide a protected window or change its mouse. So the window takes no clicks itself: its
	-- catcher, BagSmith's own frame under every button, takes its empty space and dragging, and can be switched off in
	-- combat when the window is closed as far as the player can tell (DE:Close).
	f:EnableMouse(false)
	f.bsCatcher = CreateFrame("Frame", nil, f)
	f.bsCatcher:SetAllPoints(f); f.bsCatcher:SetFrameLevel(f:GetFrameLevel()); f.bsCatcher:EnableMouse(true)
	f.bsCatcher:RegisterForDrag("LeftButton")
	f.bsCatcher:SetScript("OnDragStart", function() local own = f:GetScript("OnDragStart"); if own then own(f) end end)
	f.bsCatcher:SetScript("OnDragStop", function() local own = f:GetScript("OnDragStop"); if own then own(f) end end)
	if f.SetToplevel then f:SetToplevel(true) end   -- above the bags window, and forward when clicked, like Settings
	-- the corner X (Modern; the Classic chrome brings its own)
	f.closeX = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Close"], function() DE:Close() end)
	ns.WindowCloseIcon(f.closeX)   -- (2.0.0-beta19) the larger X every window's close button wears
	f.closeX:SetSize(18, 18); f.closeX:SetPoint("TOPRIGHT", -10, -10)
	f:SetMovable(true); f:RegisterForDrag("LeftButton")
	-- a frame anchored to another frame leaps when moved or sized: it is put on the screen first, at its own spot
	-- (1.5.7, C3) moving or sizing a protected window is blocked in combat, whatever the combat lock: both do nothing then
	-- (this script also serves the catcher and Classic's title band)
	-- (1.7.0-beta2) nor while Lock Windows is on
	f:SetScript("OnDragStart", function(self) if InCombatLockdown() or ns:WindowsLocked() then return end; self.bsMoving = true; DE.ToScreen(self); self:StartMoving() end)
	-- (1.6.0-beta6, the beta5 audit's F4) a move or resize begun before combat and released during it finishes when combat
	-- ends (stopping a protected window's move is blocked in combat); DE:FinishGesture does it, and saves where it ended
	f:SetScript("OnDragStop", function(self)
		if not self.bsMoving then return end
		if InCombatLockdown() then ns:Safely("de:gesture", function() DE:FinishGesture() end); return end
		DE:FinishGesture()
	end)
	-- resizable, the size remembered
	if f.SetResizable then f:SetResizable(true) end
	if f.SetResizeBounds then f:SetResizeBounds(self.MIN_W, self.MIN_H) elseif f.SetMinResize then f:SetMinResize(self.MIN_W, self.MIN_H) end
	f.grip = CreateFrame("Button", nil, f); f.grip:SetSize(16, 16); f.grip:SetPoint("BOTTOMRIGHT", -4, 4)
	f.grip.bsNoNav = true   -- (2.5.0-beta14) not a place for the controller to stop (A did nothing there): passed over, as the bags' grip
	f.grip.tex = f.grip:CreateTexture(nil, "OVERLAY"); f.grip.tex:SetAllPoints(); f.grip.tex:SetTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	-- (1.7.3-beta4, Shweep: "extend this to all our windows that resize") the grip drags the shared outline
	-- (Frames/Outline.lua), not the window: the window keeps its size until the button is let go. The outline goes at
	-- once on release, even in combat; the window takes its size then, or when combat ends (a protected window).
	f.grip:SetScript("OnMouseDown", function()
		if InCombatLockdown() or ns:WindowsLocked() then return end
		DE.ToScreen(f)
		if ns.Outline:Start(f, self.MIN_W, self.MIN_H) then f.bsSizing = true end
	end)
	f.grip:SetScript("OnMouseUp", function()
		if not f.bsSizing then return end
		DE:EndOutline()
		if InCombatLockdown() then ns:Safely("de:gesture", function() DE:FinishGesture() end); return end
		DE:FinishGesture()
	end)
	f.grip:SetShown(not ns:WindowsLocked())   -- (1.7.0-beta2) no grip while Lock Windows is on
	f:SetScript("OnSizeChanged", function() if f:IsShown() then DE:Layout() end end)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 12, -12); f.title:SetText(L["Disenchant Helper"])
	f.sub = f:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.sub:SetPoint("TOPLEFT", f.title, "BOTTOMLEFT", 0, -3)
	f.sub:SetJustifyH("LEFT"); f.sub:SetWordWrap(true)
	-- beside the count: how many items the list holds back, and why on hover (1.3.0)
	f.heldLine = f:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.heldLine:Hide()
	f.heldInfo = ns.Why.InfoButton(f); f.heldInfo:Hide()
	-- (1.11.0-beta6) a way to see them in the list (DE:ShowHeld). (1.11.0-beta7, Shweep: "the button in header is
	-- hard to find, end of the reg list would possibly be better") The switch is the Held Back band at the end of
	-- the offered rows now (DE:Paint); the empty card keeps a button of its own.
	-- the current item: icon, name, values, the recommendation; one row of buttons beneath
	f.cur = CreateFrame("Frame", nil, f); f.cur:SetHeight(84); f.cur:SetPoint("TOPLEFT", 12, -56); f.cur:SetPoint("TOPRIGHT", -12, -56)
	f.cur.icon = f.cur:CreateTexture(nil, "ARTWORK"); f.cur.icon:SetSize(40, 40); f.cur.icon:SetPoint("TOPLEFT", 0, -2)
	f.cur.name = f.cur:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontNormal")); f.cur.name:SetPoint("TOPLEFT", f.cur.icon, "TOPRIGHT", 8, 0); f.cur.name:SetPoint("RIGHT", f.cur, "RIGHT", 0, 0); f.cur.name:SetJustifyH("LEFT")
	f.cur.values = f.cur:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.cur.values:SetPoint("TOPLEFT", f.cur.name, "BOTTOMLEFT", 0, -3); f.cur.values:SetPoint("RIGHT", f.cur, "RIGHT", 0, 0); f.cur.values:SetJustifyH("LEFT")
	f.cur.verdict = f.cur:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.cur.verdict:SetPoint("TOPLEFT", f.cur.values, "BOTTOMLEFT", 0, -3); f.cur.verdict:SetPoint("RIGHT", f.cur, "RIGHT", 0, 0); f.cur.verdict:SetJustifyH("LEFT")
	-- (2.7.5) the near miss, said (DE:WhyLine): one line in the room there is above the buttons, never wrapped
	f.cur.why = f.cur:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.cur.why:SetPoint("TOPLEFT", f.cur.verdict, "BOTTOMLEFT", 0, -3); f.cur.why:SetJustifyH("LEFT"); f.cur.why:SetWordWrap(false)
	-- the right half: the likely results, a thin rule between the halves
	f.cur.rule = f.cur:CreateTexture(nil, "ARTWORK"); f.cur.rule:SetWidth(1); f.cur.rule:SetPoint("TOP", f.cur, "TOP", 0, 0); f.cur.rule:SetPoint("BOTTOM", f.cur, "BOTTOM", 0, 0); f.cur.rule:SetColorTexture(1, 1, 1, 0.15)
	-- (2.3.0-beta3, Shweep: "a tooltip on item in header of DE helper not just for items moused over in the list below")
	-- the item at the top, its icon and the lines beside it (left of the rule, clear of the buttons below and of the
	-- info button on the right): the same tooltip as its row in the list (DE:RowTip), for the item shown there
	f.cur.hover = CreateFrame("Frame", nil, f.cur)
	f.cur.hover:SetPoint("TOPLEFT", f.cur.icon, "TOPLEFT", 0, 0)
	f.cur.hover:SetPoint("BOTTOMLEFT", f.cur.icon, "BOTTOMLEFT", 0, -14)   -- (2.7.5) over the near miss's line too; the buttons start 4 lower
	f.cur.hover:SetPoint("RIGHT", f.cur.rule, "LEFT", -6, 0)
	f.cur.hover:EnableMouse(true)
	f.cur.hover:SetScript("OnEnter", function(self) if self.entry then DE:RowTip(self) end end)
	f.cur.hover:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	f.cur.likelyHead = f.cur:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontNormalSmall")); f.cur.likelyHead:SetPoint("TOPLEFT", f.cur.rule, "TOPRIGHT", 10, -2); f.cur.likelyHead:SetPoint("RIGHT", f.cur, "RIGHT", 0, 0); f.cur.likelyHead:SetJustifyH("LEFT")
	f.cur.likely = f.cur:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.cur.likely:SetPoint("TOPLEFT", f.cur.likelyHead, "BOTTOMLEFT", 0, -2); f.cur.likely:SetPoint("RIGHT", f.cur, "RIGHT", 0, 0); f.cur.likely:SetJustifyH("LEFT"); f.cur.likely:SetJustifyV("TOP"); f.cur.likely:SetWordWrap(true)
	-- (1.8.0) its 10 px follows Text Size (DE:ApplyTextSize)
	-- the basis on its own short line at the bottom of the box, never wrapping
	f.cur.basis = f.cur:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.cur.basis:SetPoint("BOTTOMLEFT", f.cur.rule, "BOTTOMRIGHT", 10, 2); f.cur.basis:SetJustifyH("LEFT"); f.cur.basis:SetWordWrap(false)
	-- (1.5.8) an (i) right after the count, explaining that it's shared (Shweep: it read as if it were per item)
	f.cur.info = ns.Why.InfoButton(f.cur)
	DE.ApplyTextSize(f)
	f.cur.info:SetPoint("LEFT", f.cur.basis, "RIGHT", 4, 0)
	f.cur.info.title = L["Your Disenchant Results"]
	f.cur.info.lines = {
		L["Items of the same rarity and level range share this count. Uncommon weapons and armor count separately."],   -- (2.5.0-beta3: "Rarity everywhere")
		-- (2.3.0-beta1, the plain-words pass, batch 1 #5 and audit #26)
		L["After %d disenchants, the estimates come from your own results."]:format(DE.CALIBRATE_AT),
	}
	-- (its 10 px follows Text Size too: DE.ApplyTextSize)
	local b = self:Button(f.cur)
	b:ClearAllPoints(); b:SetPoint("BOTTOMLEFT", f.cur, "BOTTOMLEFT", 0, 0)
	f.skip = ns.TextButton(f.cur, L["Skip"], 66, function() DE:Skip() end); f.skip:SetHeight(24); f.skip:SetPoint("LEFT", b, "RIGHT", 6, 0)
	f.skip.tip = L["Pass on it for now"]
	f.never = ns.TextButton(f.cur, L["Exclude"], 70, function() DE:NeverCurrent() end); f.never:SetHeight(24); f.never:SetPoint("LEFT", f.skip, "RIGHT", 6, 0)
	f.never.tip = L["Add it to your DE Exclusion List"]
	-- (1.5.8) A button like its neighbours with the pouch from List view's Junk column as its label (the word ran past the
	-- vertical rule over the count line in narrower windows; a bare icon didn't look like a button: Shweep). The pouch is
	-- the label, so both skins dress and place it like any button's text; the row ends at 324, before the rule (330+).
	f.junk = ns.TextButton(f.cur, "|TInterface\\AddOns\\BagSmith\\Media\\ui-pouch.tga:16:16|t", 30, function() DE:JunkCurrent() end)
	f.junk:SetHeight(24); f.junk:SetPoint("LEFT", f.never, "RIGHT", 6, 0)
	f.junk.tip = L["Mark as Junk"]
	f.junk.tipSub = L["Sell Junk will sell it at your next vendor."]
	-- (1.11.0-beta6) For a held-back row: Offer Anyway beside the Disenchant button (greyed then: nothing is armed),
	-- with Skip after it. For a piece the player offered: Hold Back, where Exclude sits for any other piece.
	-- (1.11.0-beta8, Shweep: "instead of offer anyway, have Disenchant button be Disenchant Anyway. think that will
	-- be more intuitive") An ordinary button lying exactly over the Disenchant button while a held-back row is in the
	-- panel (the secure button under it is disarmed and greyed then). A click on it is the offer, never a cast; the
	-- real button, in the same place, comes alive DE.ARM_HOLD seconds later, so a double click can't do both.
	f.offer = ns.TextButton(f.cur, L["Disenchant Anyway"], 140, function() DE:OfferAnyway() end); f.offer:Hide()
	f.offer:SetPoint("TOPLEFT", b, "TOPLEFT", 0, 0); f.offer:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", 0, 0)
	if f.offer.SetFrameLevel and b.GetFrameLevel then f.offer:SetFrameLevel((b:GetFrameLevel() or 1) + 5) end
	f.offer.tip = L["Disenchant this piece anyway"]
	-- (2.3.0-beta1, the plain-words pass, batch 1 #6)
	f.offer.tipSub = L["Ignores why it's held back, for this piece only, until you close the helper. Then click Disenchant."]
	f.unoffer = ns.TextButton(f.cur, L["Hold Back"], 70, function() DE:TakeBack() end); f.unoffer:SetHeight(24); f.unoffer:SetPoint("LEFT", f.skip, "RIGHT", 6, 0); f.unoffer:Hide()
	f.unoffer.tip = L["Take back your offer"]
	f.unoffer.tipSub = L["The piece goes back under Held Back."]
	-- the list: a selection dot, the item, three values, the recommendation
	f.heads = {}
	for i = 1, #COLS do
		local h = f:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontNormalSmall")); h:SetJustifyH("LEFT")
		f.heads[i] = h
	end
	f.rows = {}
	f.scroll = CreateFrame("ScrollFrame", "BagSmithDisenchantScroll", f, "UIPanelScrollFrameTemplate")
	f.child = CreateFrame("Frame", nil, f.scroll); f.child:SetSize(W - 44, 10); f.scroll:SetScrollChild(f.child)
	ns.WheelStep(f.scroll, ROW * ns.WHEEL_ROWS)   -- (1.7.5-beta1) the wheel: two rows a notch (Init.lua, ns.WheelStep)
	f.status = f:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.status:SetPoint("BOTTOMLEFT", 12, 36); f.status:SetWidth(W - 24); f.status:SetJustifyH("LEFT"); f.status:SetWordWrap(true)
	f.close = ns.TextButton(f, L["Close"], 70, function() DE:Close() end); f.close:SetHeight(22); f.close:SetPoint("BOTTOMRIGHT", -12, 10)
	-- consider skipped items again: a small undo arrow at the top right, only while something is skipped
	-- (2.3.0-beta1, the plain-words pass, batch 1 #7)
	f.refresh = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-undo.tga", L["Bring back skipped items"], function() DE:ClearSkipped() end)
	f.refresh:SetSize(18, 18); f.refresh:SetPoint("RIGHT", f.closeX, "LEFT", -6, 0); f.refresh:Hide()
	-- the empty state: the icon, a headline and one line, in the middle of the list area
	f.empty = CreateFrame("Frame", nil, f); f.empty:SetPoint("TOPLEFT", 12, -56); f.empty:SetPoint("BOTTOMRIGHT", -12, 44); f.empty:Hide()
	f.empty.icon = f.empty:CreateTexture(nil, "ARTWORK"); f.empty.icon:SetSize(64, 64); f.empty.icon:SetPoint("CENTER", f.empty, "CENTER", 0, 60); f.empty.icon:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-disenchant-large.tga"); f.empty.icon:SetAlpha(0.6)
	f.empty.head = f.empty:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.empty.head:SetPoint("TOP", f.empty.icon, "BOTTOM", 0, -10)
	-- the body in pieces: the count, the haul one material per line, the value in gold, then what was set aside
	f.empty.count = f.empty:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlight")); f.empty.count:SetPoint("TOP", f.empty.head, "BOTTOM", 0, -8); f.empty.count:SetWidth(400); f.empty.count:SetJustifyH("CENTER"); f.empty.count:SetWordWrap(true)
	f.empty.haul = f.empty:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.empty.haul:SetPoint("TOP", f.empty.count, "BOTTOM", 0, -6); f.empty.haul:SetWidth(400); f.empty.haul:SetJustifyH("CENTER"); f.empty.haul:SetWordWrap(true)
	f.empty.value = f.empty:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontNormal")); f.empty.value:SetPoint("TOP", f.empty.haul, "BOTTOM", 0, -8); f.empty.value:SetWidth(400); f.empty.value:SetJustifyH("CENTER")
	-- (1.11.0-beta4) what the session comes to, when this sitting isn't all of it, and a way into Results
	f.empty.session = f.empty:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.empty.session:SetWidth(400); f.empty.session:SetJustifyH("CENTER"); f.empty.session:SetWordWrap(true); f.empty.session:Hide()
	f.empty.results = ns.TextButton(f.empty, L["See Results"], 100, function() DE:ShowResults(true) end); f.empty.results:SetHeight(22); f.empty.results:Hide()
	f.empty.line = f.empty:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.empty.line:SetPoint("TOP", f.empty.value, "BOTTOM", 0, -16); f.empty.line:SetWidth(360); f.empty.line:SetJustifyH("CENTER"); f.empty.line:SetWordWrap(true)
	-- (2.3.0-beta1, the plain-words pass, audit #15)
	f.empty.skipped = ns.TextButton(f.empty, L["Bring back skipped"], 160, function() DE:ClearSkipped() end); f.empty.skipped:SetHeight(22); f.empty.skipped:SetPoint("TOP", f.empty.line, "BOTTOM", 0, -10); f.empty.skipped:Hide()
	f.empty.held = f.empty:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.empty.held:Hide()
	f.empty.heldInfo = ns.Why.InfoButton(f.empty); f.empty.heldInfo:Hide()
	f.empty.heldShow = ns.TextButton(f.empty, L["Show Held Back"], 120, function() DE:ShowHeld(true) end); f.empty.heldShow:SetHeight(22); f.empty.heldShow:Hide()   -- (1.11.0-beta6; beta7: centred, on its own line)
	f.empty.heldShow.tip = DE.HELD_TIP; f.empty.heldShow.tipSub = DE.HELD_TIP_SUB
	f.empty.never = ns.TextButton(f.empty, L["DE Exclusion List..."], 140, function() DE:ManageNever() end); f.empty.never:SetHeight(22); f.empty.never:Hide()
	-- the footer: what the mats values are, centered beside Close
	-- centered on the window itself, like the title and the card (the line is short enough to clear Close)
	f.footer = f:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); f.footer:SetPoint("BOTTOMLEFT", 12, 13); f.footer:SetPoint("BOTTOMRIGHT", -12, 13); f.footer:SetJustifyH("CENTER")
	-- (2.3.0-beta1, the plain-words pass, batch 1 #8)
	f.footer:SetText(L["Mats are estimates and get better as you disenchant."]); f.footer:SetWordWrap(false)
	-- (1.11.0-beta3) Results: a button across from Close, and the view it swaps the list for (DE:PaintResults)
	f.resultsBtn = ns.TextButton(f, L["Results"], 70, function() DE:ToggleResults() end); f.resultsBtn:SetHeight(22); f.resultsBtn:SetPoint("BOTTOMLEFT", 12, 10)
	f.resultsBtn.tip = L["What your disenchants gave you"]
	f.resultsBtn.tipSub = L["This session and all time. Click again for the list."]
	-- (1.12.0-beta4, Shweep: "we have excess space at top in DE helper when in results screen") Results starts right
	-- under the title, where the count line is in the list view (that line is hidden here, and Results began 18 px
	-- below it: an empty band). -34 clears the title in the Modern look and the window's own title bar in Classic
	-- (26 px); the room goes to the results themselves.
	DE.RESULTS_TOP = -34
	f.results = CreateFrame("Frame", nil, f); f.results:SetPoint("TOPLEFT", 12, DE.RESULTS_TOP); f.results:SetPoint("BOTTOMRIGHT", -12, 40); f.results:Hide()
	do
		local R = f.results
		R.tabSession = ns.TextButton(R, L["This Session"], 100, function() DE:SetResultsTab("session") end); R.tabSession:SetHeight(22); R.tabSession:SetPoint("TOPLEFT", 0, 0)
		R.tabSession.tip = L["Since you logged in"]
		R.tabAll = ns.TextButton(R, L["All Time"], 80, function() DE:SetResultsTab("all") end); R.tabAll:SetHeight(22); R.tabAll:SetPoint("LEFT", R.tabSession, "RIGHT", 6, 0)
		R.tabAll.tip = L["Every disenchant on record, on all your characters"]
		R.back = ns.TextButton(R, L["Back to List"], 96, function() DE:ShowResults(false) end); R.back:SetHeight(22); R.back:SetPoint("TOPRIGHT", 0, 0)
		R.scroll = CreateFrame("ScrollFrame", "BagSmithDisenchantResultsScroll", R, "UIPanelScrollFrameTemplate")
		R.scroll:SetPoint("TOPLEFT", 0, -32); R.scroll:SetPoint("BOTTOMRIGHT", -26, 0)
		R.child = CreateFrame("Frame", nil, R.scroll); R.child:SetSize(W - 50, 10); R.scroll:SetScrollChild(R.child)
		ns.WheelStep(R.scroll, RESULT_ROW * ns.WHEEL_ROWS)
		R.rows = {}
	end
	f.classicSpec = ns.Classic.DialogSpec(f, { hide = { f.closeX }, close = function() DE:Close() end, restore = function() ns.Skins:ApplyBackdrop(f); local s = ns.Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	-- (1.6.0-beta7, the beta6 audit's R2) a skin, accent or profile change in combat: the window is protected (its secure
	-- button's parent chain), and dressing it (Classic:Dress) resizes it, which is blocked then, open or closed. The whole
	-- skin waits and is applied once when combat ends, from the skin, accent and profile in force then (DE:SkinNow).
	local function skin(fr)
		ns.Skins:ApplyBackdrop(fr); local s = ns.Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading)); fr.sub:SetTextColor(unpack(s.muted)); fr.status:SetTextColor(unpack(s.muted)); fr.footer:SetTextColor(unpack(s.muted))
		fr.empty.head:SetTextColor(unpack(s.heading)); fr.empty.line:SetTextColor(unpack(s.muted))
		do local ar, ag, ab = ns.Skins:Accent(); fr.empty.icon:SetVertexColor(ar, ag, ab) end   -- the art, tinted with the accent
		fr.empty.count:SetTextColor(unpack(s.text)); fr.empty.haul:SetTextColor(unpack(s.muted)); fr.empty.value:SetTextColor(unpack(s.heading))
		fr.empty.session:SetTextColor(unpack(s.text))
		fr.cur.likelyHead:SetTextColor(unpack(s.heading)); fr.cur.likely:SetTextColor(unpack(s.muted)); fr.cur.basis:SetTextColor(unpack(s.muted)); fr.cur.why:SetTextColor(unpack(s.muted))
		for _, h in ipairs(fr.heads) do h:SetTextColor(unpack(s.heading)) end
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		if ns.Classic.DressScrollBar then ns.Classic:DressScrollBar(fr.scroll, ns.Classic.IsOn()); ns.Classic:DressScrollBar(fr.results.scroll, ns.Classic.IsOn()) end
		if fr.results:IsShown() then DE:PaintResults() end   -- (1.11.0-beta3) its lines take the skin's colors
	end
	DE.skinHelper = skin
	ns.Skins:Register(f, function(fr)
		if InCombatLockdown() then DE.skinPending = true; return end
		DE.skinPending = nil
		skin(fr)
	end)
	f:SetScript("OnHide", function()
		DE:Arm(nil)
		if DE.session and (DE.session.done or 0) > 0 then
			local skipped = DE:SkippedCount()
			ns:Print(L["Disenchant Helper: %s"], DE:SessionSummary() .. (skipped > 0 and (" " .. L["%d skipped."]:format(skipped)) or ""))
			DE.sessionClosed = true
		end
		if ns.Window and ns.Window.main and ns.Window.main.RefreshToolbar then ns.Window.main:RefreshToolbar() end
	end)
	f:SetScript("OnShow", function()
		-- a new sitting after one that disenchanted something starts its counts over
		if DE.sessionClosed then DE.session = nil; DE.done = nil; DE.sessionClosed = nil end
		if f.Raise then f:Raise() end
		DE:Layout(); DE:Refresh()
		if ns.Window and ns.Window.main and ns.Window.main.RefreshToolbar then ns.Window.main:RefreshToolbar() end
	end)
	f:Hide()
	-- (1.5.4) Escape closes it like its Close button. (1.5.6) In combat too, as far as the player can tell (DE:Close), and
	-- it fades in combat like the bags window.
	ns:CloseOnEscape(f, function() DE:Close() end)
	ns:CombatWindow(f)
	-- (1.11.0-beta8, the beta7 re-audit's B7-3) and hidden by whatever means, its question goes with it
	f:HookScript("OnHide", function() DE:DropQuestion(); DE:AfterClose() end)
	-- (1.7.3-beta4) closed mid-resize: no outline left on screen; the resize is dropped (out of combat; in combat the
	-- gesture still finishes when combat ends, with what the outline had)
	f:HookScript("OnHide", function()
		if not ns.Outline:Active(f) then return end
		if InCombatLockdown() then DE:EndOutline() else ns.Outline:Cancel(f); f.bsSizing = nil end
	end)
	self.frame = f
	self:Layout()
	-- (2.5.0-beta19) with a controller, it starts on the item chosen to disenchant (its row's dot filled)
	f.ctlFirst = function(fr)
		for _, r in ipairs(fr.rows or {}) do
			if r:IsShown() and r.entry and r.dotFill and r.dotFill:IsShown() then return r end
		end
		return nil
	end
	-- (2.5.0-beta30, Shweep on beta29: "when moving up on line items in DE helper it brings you to Hold Back first and not
	-- Disenchant") the rows run the list's width, so Up by the line rule took the button over a row's middle (Hold Back,
	-- Exclude): Up from the list into the buttons above it goes to the Disenchant button (or Disenchant Anyway over it)
	f.ctlLinks = function(fr, want)
		local main = DE:GamepadStop()
		if not main then return end
		for _, r in ipairs(fr.rows or {}) do
			local n = want[r]
			local up = n and n.UP
			if type(up) == "table" and up ~= main and up.GetParent and up:GetParent() == fr.cur then n.UP = main end
		end
	end
	-- (2.7.3-beta2, Shweep: "Yes fix them for the rare cases and the DE issue with the corner buttons") Up and Down keep to
	-- the list's rows while it has any that way, in view or not (C:PagePick: the list wheeled under the gamepad's choice,
	-- or the window sized so short that two or three rows show); after its last row, Down goes to Results (Right then to
	-- Close), and Up from Results or Close comes back to the list's lowest row showing (C:UnderList)
	f.ctlPage, f.ctlUnder = true, f.scroll
	-- (2.5.0-beta5) with a controller: watched once its own scripts are set (its OnShow is set above, and a set script
	-- replaces a hook made before it)
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta5) with a controller
	return f
end
-- (1.6.0-beta6, F4) Ends a move or resize: stops it, saves the spot or size, lays the window out again. Out of combat only
-- (callers defer it with ns:Safely); combat starting mid-gesture finishes it at once when the game still allows it, else
-- when combat ends.
-- (1.7.3-beta4) The outline's size, taken when the grip is let go (or the gesture ends), kept for FinishGesture: the
-- outline itself is gone at once, combat or not.
function DE:EndOutline()
	local f = self.frame
	if not f then return end
	local w, h = ns.Outline:Finish(f)
	if w then f.bsOutlineSize = { w, h } end
end
function DE:FinishGesture()
	local f = self.frame
	if not f then return end
	if f.bsSizing then self:EndOutline() end   -- (combat starting mid-drag: the outline ends now)
	if InCombatLockdown() then return end
	local moved, sized = f.bsMoving, f.bsSizing
	if not (moved or sized) then return end
	f.bsMoving, f.bsSizing = nil, nil
	f:StopMovingOrSizing()
	-- (1.7.3-beta4) the window takes the outline's size (anchored at its top-left by DE.ToScreen when the drag began)
	local size = f.bsOutlineSize
	f.bsOutlineSize = nil
	if sized and size then f:SetSize(size[1], size[2]) end
	if moved then
		local point, _, rel, x, yy = f:GetPoint(1)
		if point then ns.db.dePos = { point, "UIParent", rel or point, math.floor(x + 0.5), math.floor(yy + 0.5) } end
	end
	if sized then
		ns.db.deSize = { math.floor(f:GetWidth() + 0.5), math.floor(f:GetHeight() + 0.5) }
		self:Layout()
		if f:IsShown() and not f.bsSoftClosed then self:Paint() end
	end
end
-- (1.8.0) Text Size in the item panel: its height grows with the text, and the likely results' and basis's small
-- lines (10 px at 100%) follow it, in the chosen face.
function DE.ApplyTextSize(f)
	if not (f and f.cur) then return end
	local F = ns.Fonts
	-- the panel holds the secure button (a protected frame): its height changes out of combat only, and only when it
	-- must; the layout after combat (DE:SkinNow, DE:Refresh) sets it then
	local h = F and F:Grow(84) or 84
	if math.abs((f.cur:GetHeight() or 0) - h) > 0.5 then
		-- (1.8.0-beta16, the beta15 audit's F2) in combat the change waits, and is made when combat ends: the layout
		-- runs again then, with the latest size (nothing else redid it, so the panel kept its old height)
		if InCombatLockdown() then DE.layoutAfterCombat = true else f.cur:SetHeight(h) end
	end
	local path, flags = F and F:Face("GameFontHighlightSmall")
	local px = F and F:Px(10) or 10
	for _, t in ipairs({ f.cur.likely, f.cur.basis }) do
		if path and t and t.SetFont then pcall(t.SetFont, t, path, px, flags or "") end
	end
end
-- Places the headers under the button row and sizes the columns to the window.
function DE:Layout()
	local f = self.frame
	if not f then return end
	local width = f:GetWidth() or W
	f.sub:SetWidth(width - 24)
	-- the rule splits the item panel: the left half holds the item and its buttons (at least 330 px), the right the likely results
	local leftW = math.max(330, math.floor((width - 24) * 0.55))
	f.cur.rule:ClearAllPoints(); f.cur.rule:SetPoint("TOP", f.cur, "TOPLEFT", leftW, 0); f.cur.rule:SetPoint("BOTTOM", f.cur, "BOTTOMLEFT", leftW, 0)
	f.cur.name:SetWidth(leftW - 48 - 8); f.cur.values:SetWidth(leftW - 48 - 8); f.cur.verdict:SetWidth(leftW - 48 - 8); f.cur.why:SetWidth(leftW - 48 - 8)
	f.status:SetWidth(width - 24)
	local cols = self:Columns(width)
	f.cols = cols
	-- (1.8.0) the item panel grows with Text Size
	DE.ApplyTextSize(f)
	local curH = f.cur:GetHeight() or 84   -- (as set: in combat it waits)
	local headY = -(56 + curH + 10)
	for i, c in ipairs(cols) do
		local h = f.heads[i]
		h:ClearAllPoints(); h:SetPoint("TOPLEFT", 12 + c[2], headY); h:SetText(c[1]); h:SetWidth(c[3])
	end
	f.scroll:ClearAllPoints(); f.scroll:SetPoint("TOPLEFT", 12, headY - 16); f.scroll:SetPoint("BOTTOMRIGHT", -30, 56)
	f.child:SetWidth(width - 44)
	for _, r in ipairs(f.rows) do
		r:SetWidth(width - 44)
		for c, t in ipairs(r.cells) do t:ClearAllPoints(); t:SetPoint("LEFT", cols[c][2], 0); t:SetWidth(cols[c][3]) end
	end
end

local function row(f, i)
	local r = f.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, f.child); r:SetSize((f:GetWidth() or W) - 44, ROW)
	r:SetPoint("TOPLEFT", 0, -(i - 1) * ROW)
	r.cells = {}
	for c = 1, #f.cols do
		local t = r:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); t:SetPoint("LEFT", f.cols[c][2], 0); t:SetWidth(f.cols[c][3]); t:SetJustifyH("LEFT")
		t:SetWordWrap(false)   -- a value too long for its column is cut, never wrapped onto a second line
		r.cells[c] = t
	end
	-- the selection dot in the first column: a radio-style ring, filled on the selected row
	r.dot = r:CreateTexture(nil, "ARTWORK"); r.dot:SetSize(12, 12); r.dot:SetPoint("LEFT", 1, 0)
	r.dot:SetTexture("Interface\\Buttons\\UI-RadioButton"); r.dot:SetTexCoord(0, 0.25, 0, 1)
	r.dotFill = r:CreateTexture(nil, "OVERLAY"); r.dotFill:SetSize(12, 12); r.dotFill:SetPoint("LEFT", 1, 0)
	r.dotFill:SetTexture("Interface\\Buttons\\UI-RadioButton"); r.dotFill:SetTexCoord(0.25, 0.5, 0, 1); r.dotFill:Hide()
	r.hl = r:CreateTexture(nil, "BACKGROUND"); r.hl:SetAllPoints(); r.hl:SetColorTexture(1, 1, 1, 0.08); r.hl:Hide()
	-- (1.11.0-beta7) the Held Back band: a tinted row with a rule above it and a chevron, which is the switch; and
	-- the lock a held-back row wears where an offered row has its selection ring
	r.band = r:CreateTexture(nil, "BACKGROUND"); r.band:SetAllPoints(); r.band:SetColorTexture(1, 0.82, 0, 0.07); r.band:Hide()
	r.rule = r:CreateTexture(nil, "BORDER"); r.rule:SetHeight(1); r.rule:SetPoint("TOPLEFT", 0, 0); r.rule:SetPoint("TOPRIGHT", 0, 0); r.rule:SetColorTexture(1, 0.82, 0, 0.35); r.rule:Hide()
	r.chev = r:CreateTexture(nil, "ARTWORK"); r.chev:SetSize(12, 12); r.chev:SetPoint("LEFT", 1, 0); r.chev:Hide()
	r.lock = r:CreateTexture(nil, "ARTWORK"); r.lock:SetSize(12, 12); r.lock:SetPoint("LEFT", 1, 0); r.lock:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-lock.tga"); r.lock:SetVertexColor(1, 0.6, 0.25); r.lock:Hide()
	r:SetScript("OnClick", function(self)
		if self.heading then DE:ShowHeld(not DE.showHeld) elseif self.entry then DE:Select(self.entry) end
	end)
	r:SetScript("OnEnter", function(self)
		if self.heading then
			if GameTooltip and ns.HelpTipsOK and ns.HelpTipsOK() then
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); ns.TipText(GameTooltip, DE.HELD_TIP); ns.TipLine(GameTooltip, DE.HELD_TIP_SUB, 0.8, 0.8, 0.8, true); GameTooltip:Show()
			end
			return
		end
		DE:RowTip(self)
	end)
	r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	f.rows[i] = r
	return r
end

local function qcolor(q)
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then return c.r, c.g, c.b end
	return 1, 1, 1
end
-- (1.7.3-beta5, Shweep) The likely results as rows: each material's name in its rarity color, softly underlined, shows
-- the item's tooltip on hover (by item ID, so it works in every language); the amount and odds follow in the muted
-- color. Shown under "Likely results" in the item panel's right half.
local LIKELY_ROW = 13
local function likelyRowH() return ns.Fonts and ns.Fonts:Grow(LIKELY_ROW) or LIKELY_ROW end
local function likelyRow(f, i)
	f.cur.likelyRows = f.cur.likelyRows or {}
	local r = f.cur.likelyRows[i]
	if r then return r end
	r = CreateFrame("Button", nil, f.cur)
	local font, _, flags
	if f.cur.likely.GetFont then font, _, flags = f.cur.likely:GetFont() end
	r.name = r:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall"))
	r.name:SetPoint("LEFT", r, "LEFT", 0, 0); r.name:SetJustifyH("LEFT"); r.name:SetWordWrap(false)
	r.rest = r:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall"))
	r.rest:SetPoint("LEFT", r.name, "RIGHT", 0, 0); r.rest:SetPoint("RIGHT", r, "RIGHT", 0, 0)
	r.rest:SetJustifyH("LEFT"); r.rest:SetWordWrap(false)
	-- the soft underline, under the name only
	r.line = r:CreateTexture(nil, "ARTWORK")
	r.line:SetTexture("Interface\\Buttons\\WHITE8X8")
	r.line:SetPoint("TOPLEFT", r.name, "BOTTOMLEFT", 0, -1); r.line:SetPoint("TOPRIGHT", r.name, "BOTTOMRIGHT", 0, -1)
	r:SetScript("OnEnter", function(self)
		if self.c then self.line:SetVertexColor(self.c[1], self.c[2], self.c[3], 0.9) end
		if self.id and ns.TooltipsOK() then
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show()
		end
	end)
	r:SetScript("OnLeave", function(self)
		if self.c then self.line:SetVertexColor(self.c[1], self.c[2], self.c[3], 0.4) end
		GameTooltip:Hide()
	end)
	f.cur.likelyRows[i] = r
	return r
end
DE.LikelyRow = likelyRow
function DE:PaintLikely(parts)
	local f = self.frame
	-- (1.8.0) rows placed and sized at the current Text Size
	local rh = likelyRowH()
	local path, flags = ns.Fonts and ns.Fonts:Face("GameFontHighlightSmall")
	local px = ns.Fonts and ns.Fonts:Px(10) or 10
	local muted = (ns.Skins and ns.Skins.Current and ns.Skins:Current().muted) or { 0.7, 0.7, 0.7 }
	for i, p in ipairs(parts or {}) do
		local r = likelyRow(f, i)
		r:ClearAllPoints(); r:SetHeight(rh)
		r:SetPoint("TOPLEFT", f.cur.likelyHead, "BOTTOMLEFT", 0, -2 - (i - 1) * rh)
		r:SetPoint("RIGHT", f.cur, "RIGHT", 0, 0)
		if path and r.name.SetFont then pcall(r.name.SetFont, r.name, path, px, flags or ""); pcall(r.rest.SetFont, r.rest, path, px, flags or "") end
		local q = select(3, itemInfo(p.id)) or self.MAT_QUALITY[p.id] or 1
		local cr, cg, cb = qcolor(q)
		r.id, r.c = p.id, { cr, cg, cb }
		r.name:SetText(self.MatName(p.id)); r.name:SetTextColor(cr, cg, cb)
		r.rest:SetText(p.rest); r.rest:SetTextColor(unpack(muted))
		r.line:SetHeight(ns.Buttons and ns.Buttons.PixelSize and ns.Buttons.PixelSize(r) or 1)
		r.line:SetVertexColor(cr, cg, cb, 0.4)
		r:Show()
	end
	for i = #(parts or {}) + 1, #(f.cur.likelyRows or {}) do f.cur.likelyRows[i]:Hide() end
end

-- The wording for a missing price: one message everywhere.
-- (1.6.0) either price addon (Core/AH.lua); the name stays for anything that reads it
-- (2.3.0-beta1, the plain-words pass, batch 1 #9 and audit #4)
DE.NO_AUCTIONATOR = L["The AH column shows prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use it."]
DE.NO_PRICE_TIP = L["A ? means there's no price yet:"]   -- (2.7.3) the line over what is missing, in the item's tooltip
function DE.NoPriceTip(what)
	return ns.AH:NoPriceText(what or L["this item"])   -- (1.6.0) the source in use, with its own way to scan
end
function DE:RowTip(r)
	local e = r.entry
	if not (e and GameTooltip) then return end
	GameTooltip:SetOwner(r, "ANCHOR_RIGHT")
	GameTooltip:ClearLines()
	if e.link then GameTooltip:SetHyperlink(e.link) else ns.TipLine(GameTooltip, e.name or "") end
	ns.TipLine(GameTooltip, " ")
	if not (ns.AH and ns.AH:Available()) then ns.TipLine(GameTooltip, self.NO_AUCTIONATOR, 0.8, 0.8, 0.8, true)
	else
		-- (2.7.3) what each ? on its row stands for: the item's own auction price, a material's, or both (it said one)
		local missing = {}
		if e.ah == nil and not e.bound then missing[#missing + 1] = self.NoPriceTip(e.name) end   -- (no scan hint for a soulbound item)
		if e.matsWhy == "no-price" then missing[#missing + 1] = self.NoPriceTip(self.MatName(e.missing)) end
		if #missing > 0 then
			ns.TipLine(GameTooltip, self.NO_PRICE_TIP, 1, 0.82, 0)
			for _, t in ipairs(missing) do ns.TipLine(GameTooltip, t, 0.8, 0.8, 0.8, true) end
		end
	end
	self:WhyTip(GameTooltip, e)   -- (2.7.5)
	local lines, head = self:LikelyLines(e.rec)
	if lines then
		ns.TipLine(GameTooltip, L["Likely results (%s):"]:format(head), 1, 0.82, 0)
		for _, l in ipairs(lines) do ns.TipLine(GameTooltip, l, 0.9, 0.9, 0.9) end
	end
	-- (1.11.0-beta6) a held-back row says why, in full
	if e.held and self.HELD_INFO[e.held] then
		ns.TipLine(GameTooltip, " ")
		ns.TipLine(GameTooltip, L["Held back: %s"]:format(self.HELD_INFO[e.held].text), 1, 0.82, 0, true)
	end
	GameTooltip:Show()
end

function DE:Select(entry)
	-- (1.6.0-beta6, the beta5 audit's F2; Shweep) in combat the helper doesn't change: a row click does nothing
	if InCombatLockdown() then return end
	self:DropQuestion()   -- (1.11.0-beta7, B6-1) a question about another row doesn't follow the panel
	-- (1.11.0-beta6) a held-back row is looked at in the panel with nothing armed; any other row is armed as ever
	if entry and entry.held then self:Arm(nil); self.viewing = entry
	else self.viewing = nil; self:Arm(entry) end
	self:Paint()
end
function DE:Skip()
	local e = self.current or self.viewing   -- (1.11.0-beta6) a held-back row can be passed on too
	if not e then return end
	self:DropQuestion()
	self.skipped = self.skipped or {}
	self.skipped[e.rec.guid or (e.bag .. ":" .. e.slot)] = true
	self:Refresh()
end
function DE:NeverCurrent()
	if not self.current then return end
	self:Never()[self.current.itemID] = true
	self:Refresh()
end
function DE:JunkCurrent()
	if not (self.current and ns.Junk) then return end
	if not ns.Junk:Marked(self.current.itemID) then ns.Junk:Toggle(self.current.rec) end
	self:Refresh()
end

function DE:ValueText(v, kind, e)
	if kind == "ah" then
		if not (ns.AH and ns.AH:Available()) then return "-" end
		if e and e.bound then return L["Soulbound"] end   -- (1.6.0-beta11, Shweep's word)
		return v and self.Money(v) or DE.NO_PRICE
	elseif kind == "mats" then
		if not (ns.AH and ns.AH:Available()) then return "-" end
		if v == nil then return e and e.matsWhy == "no-price" and DE.NO_PRICE or "-" end
		return self.Money(v)
	end
	return (v or 0) > 0 and self.Money(v) or "-"
end

-- How many items are skipped this session, and how many the never list holds.
function DE:SkippedCount() local n = 0; for _ in pairs(self.skipped or {}) do n = n + 1 end return n end
function DE:NeverCount() local n = 0; for _ in pairs(self:Never()) do n = n + 1 end return n end
function DE:ClearSkipped() self.skipped = {}; if self.frame and self.frame:IsShown() then self:Refresh() end end
-- The sitting's haul in pieces for the card: the count line, the materials one per line, the value line.
function DE:SessionPieces()
	local s = self.session or { done = self.done or 0, mats = {} }
	local list = {}
	for id, count in pairs(s.mats or {}) do list[#list + 1] = { id = id, count = count } end
	table.sort(list, function(a, b) return a.count > b.count end)
	local names, value, priced = {}, 0, true
	for _, m in ipairs(list) do
		names[#names + 1] = ("%s x%d"):format(self.MatName(m.id), m.count)
		local p = ns.AH and ns.AH:Available() and ns.AH:Price({ itemID = m.id, link = "item:" .. m.id })
		if p then value = value + p * m.count else priced = false end
	end
	-- (1.11.0-beta4) with more from earlier in the session, this haul is "just now" and a line under it says what the
	-- session comes to
	local just, sess = self:JustNow()
	local more
	if sess > just then
		local _, total, unpriced = DE.Valued(self.play and self.play.mats)
		if ns.AH and ns.AH:Available() and unpriced == 0 and total > 0 then
			more = ns.LN("This session: %d item disenchanted, worth about %s.", "This session: %d items disenchanted, worth about %s.", sess):format(sess, self.Money(total))
		else more = ns.LN("This session: %d item disenchanted.", "This session: %d items disenchanted.", sess):format(sess) end
	end
	local n = s.done or 0
	return {
		count = (more and ns.LN("Just now: %d item disenchanted", "Just now: %d items disenchanted", n) or ns.LN("%d item disenchanted", "%d items disenchanted", n)):format(n),
		haul = table.concat(names, "\n"),
		value = (#names > 0 and priced and value > 0) and L["Worth about %s at current AH prices"]:format(self.Money(value)) or "",
		session = more,
	}
end
-- How many were disenchanted just now (since the Helper was opened) and this session (since login: never fewer).
function DE:JustNow()
	local just = (self.session and self.session.done) or self.done or 0
	local sess = math.max(just, self.play and self.play.n or 0)
	return just, sess
end
-- What this sitting produced in one line: items, each material with its count, and their AH value when known.
function DE:SessionSummary()
	local s = self.session or { done = self.done or 0, mats = {} }
	local just, sess = self:JustNow()   -- (1.11.0-beta4) "just now", and the session's count after it when there is more
	local n = s.done or 0
	local text = (sess > just and ns.LN("%d item disenchanted just now", "%d items disenchanted just now", n) or ns.LN("%d item disenchanted", "%d items disenchanted", n)):format(n)
	local list = {}
	for id, count in pairs(s.mats or {}) do list[#list + 1] = { id = id, count = count } end
	table.sort(list, function(a, b) return a.count > b.count end)
	local names, value, priced = {}, 0, true
	for _, m in ipairs(list) do
		names[#names + 1] = ("%s x%d"):format(self.MatName(m.id), m.count)
		local p = ns.AH and ns.AH:Available() and ns.AH:Price({ itemID = m.id, link = "item:" .. m.id })
		if p then value = value + p * m.count else priced = false end
	end
	-- (1.8.0) one sentence: "1 item disenchanted: Greater Magic Essence x2, worth about 7s 60c at current AH prices."
	-- (it was "...x2. worth about...")
	if #names > 0 then text = text .. ": " .. table.concat(names, ", ") end
	if #names > 0 and priced and value > 0 then text = text .. L[", worth about %s at current AH prices"]:format(self.Money(value)) end
	text = text .. "."
	if sess > just then text = text .. " " .. ns.LN("This session: %d item.", "This session: %d items.", sess):format(sess) end
	return text
end
-- The empty state's words: why there is nothing, and what can bring something back.
function DE:EmptyWords()
	local known, skill = self:Known(), self:Skill()
	-- (2.3.0-beta1, the plain-words pass, audit #20, as batch 1 #12)
	if not known then return L["This character can't disenchant."], L["Disenchanting comes with the Enchanting profession."] end
	local skipped, never = self:SkippedCount(), self:NeverCount()
	local parts = {}
	if skipped > 0 then parts[#parts + 1] = L["%d skipped this session"]:format(skipped) end
	if never > 0 then parts[#parts + 1] = L["%d on your DE Exclusion List"]:format(never) end
	local rest = #parts > 0 and (table.concat(parts, ", ") .. ".") or nil
	if (self.done or 0) > 0 then
		-- the haul leads whenever anything was disenchanted; what was set aside follows, apart from it
		return rest and L["Done for now."] or L["All done."], rest or "", self:SessionPieces()
	end
	if rest then return L["Nothing left to consider."], rest end
	-- items held back by skill, if any
	local heldBack, need = 0, nil
	for _, rec in ipairs(ns.items or {}) do
		if self.IsGear(rec) and (rec.quality or 0) >= self.MIN_QUALITY and skill and self.SkillFor(rec.ilvl or 0) > skill then heldBack = heldBack + 1; need = math.max(need or 0, self.SkillFor(rec.ilvl or 0)) end
	end
	-- (2.3.0-beta1, the plain-words pass, batch 1 #10)
	if heldBack > 0 then return L["Nothing you can disenchant yet."], ns.LN("%d item needs more Enchanting skill than your %d.", "%d items need more Enchanting skill than your %d.", heldBack):format(heldBack, skill) end
	-- (2.3.0-beta1, the plain-words pass, batch 1 #11 and audit #3)
	return L["Nothing to disenchant."], L["Nothing in your bags is ready to disenchant right now."]
end
------------------------------------------------------------------------
-- Results (1.11.0-beta3): what your disenchants gave you, This Session (since you logged in) and All Time (every
-- character's, from the log they share). A view of the Helper's own window: the Results button swaps the list for
-- it and back. Out of combat only, like every other change to this window (its item panel is the secure button's
-- parent); the Disenchant button is disarmed while the view is up.
------------------------------------------------------------------------
local QUALITY_NAME = { [2] = L["Uncommon"], [3] = L["Rare"], [4] = L["Epic"], [5] = L["Legendary"] }
function DE.QualityName(q) return _G["ITEM_QUALITY" .. tostring(q) .. "_DESC"] or QUALITY_NAME[q] or L["Rarity %s"]:format(tostring(q)) end
local function ahPrice(id)
	if not (ns.AH and ns.AH:Available()) then return nil end
	return ns.AH:Price({ itemID = id, link = "item:" .. id })
end
-- Materials as a list of { id, count, value }, dearest first; their total at the AH's prices now; how many have none.
local function valued(mats)
	local list, total, unpriced = {}, 0, 0
	for id, count in pairs(mats or {}) do
		if type(id) == "number" and (tonumber(count) or 0) > 0 then
			-- (1.11.0-beta5, B4-4) a price or a count that isn't a sane number is no price; a value is capped where it
			-- is multiplied, so nothing shown can run past what the game can format
			local p = ahPrice(id)
			if not (type(p) == "number" and p == p and p >= 0 and p < DE.MONEY_MAX) then p = nil end
			local v = p and math.min(math.floor(p * math.min(count, DE.COUNT_MAX) + 0.5), DE.MONEY_MAX - 1) or nil
			if v then total = math.min(total + v, DE.MONEY_MAX - 1) else unpriced = unpriced + 1 end
			list[#list + 1] = { id = id, count = count, value = v }
		end
	end
	table.sort(list, function(a, b)
		if (a.value or -1) ~= (b.value or -1) then return (a.value or -1) > (b.value or -1) end
		if a.count ~= b.count then return a.count > b.count end
		return a.id < b.id
	end)
	return list, total, unpriced
end
DE.Valued = valued   -- (1.11.0-beta4: the All done card's session line, written above this, values a haul with it)
-- The numbers behind the view. which: "session" or "all".
-- n and byQuality: the disenchants; mats, matsValue, matsUnpriced: what they gave. tracked: the disenchants whose worth
-- was noted (a session's are all noted; all time, those since 1.11). Of those n, the cn whose materials were counted
-- are the comparison: what those items would have sold for, the materials from those same disenchants, and ahead
-- (their AH value now less the best sale; nil while that isn't known).
function DE:Results(which)
	local ahOn = (ns.AH and ns.AH:Available()) and true or false
	local st = which == "all" and self:Stats() or (self.play or newStats())
	local out = { which = which, ahOn = ahOn, n = st.n or 0, byQuality = {} }
	local q, mats = st.q or {}, st.mats
	if which == "all" then
		-- every disenchant on record, those from before 1.11 too: the log has their counts and materials
		local n, all = 0, {}
		q = {}
		for key, e in pairs(self:Log()) do
			if type(key) == "string" and type(e) == "table" then
				local c = tonumber(e.n) or 0
				n = n + c
				local kq = tonumber(key:match("^f:(%d)") or key:match("^(%d)"))
				if kq and c > 0 then q[kq] = (q[kq] or 0) + c end
				for id, count in pairs(type(e.mats) == "table" and e.mats or {}) do all[id] = (all[id] or 0) + (tonumber(count) or 0) end
			end
		end
		out.n, mats = math.max(n, st.n or 0), all
	end
	for _, k in ipairs({ 2, 3, 4, 5 }) do if (q[k] or 0) > 0 then out.byQuality[#out.byQuality + 1] = { q = k, n = q[k] } end end
	out.mats, out.matsValue, out.matsUnpriced = valued(mats)
	-- (1.11.0-beta5, B4-2) ahead only when it is known: a disenchant in the comparison, every material priced now, and
	-- no counted item that lacked an auction price it could have had
	-- (1.11.0-beta6, the beta5 re-audit) and: B5-2, both sides after the auction house's cut (the items' were noted
	-- that way; the materials' total is cut here, matsNet); B5-3, not while a disenchant is still collecting its loot
	-- (pending); B5-4, not from a saved record that lost part of itself when it was read (gap)
	local open = self.castOpen
	out.pending = (open ~= nil and (GetTime() - (open.at or 0)) <= self.LOOT_WINDOW) or nil
	if (st.n or 0) > 0 then
		local _, value, unpriced = valued(st.mats)
		local t = { n = st.n, cn = math.min(st.cn or 0, st.n), vendor = st.vendor or 0, ah = st.ah or 0, ahN = st.ahN or 0, ahU = st.ahU or 0, alt = st.alt or 0,
			matsValue = value, matsNet = DE.AfterCut(value), matsUnpriced = unpriced, gap = (which == "all" and st.gap) or nil }
		t.matsKnown = t.cn > 0 and ahOn and unpriced == 0 and next(st.mats or {}) ~= nil
		if t.matsKnown and t.ahU == 0 and not out.pending and not t.gap then t.ahead = t.matsNet - t.alt end
		out.tracked = t
		out.best = type(st.best) == "table" and st.best or nil
	end
	out.partial = which == "all" and (st.n or 0) < out.n
	return out
end
local function hexOf(q)
	local r, g, b = 1, 1, 1
	local c = ITEM_QUALITY_COLORS and ITEM_QUALITY_COLORS[q]
	if c then r, g, b = c.r, c.g, c.b end
	return ("|cff%02x%02x%02x"):format(math.floor(r * 255 + 0.5), math.floor(g * 255 + 0.5), math.floor(b * 255 + 0.5))
end
local function coins(v)
	v = tonumber(v) or 0
	if v ~= v or v <= 0 then return "-" end
	return DE.Money(math.min(v, DE.MONEY_MAX - 1))   -- (1.11.0-beta5, B4-4) never more than the game can format
end
-- The view's lines, top to bottom: { kind = "head" | "row" | "note" | "gap", left, right, id (an item to show on hover) }.
function DE:ResultLines(which)
	local r = self:Results(which)
	local lines = {}
	local function add(kind, left, right, id) lines[#lines + 1] = { kind = kind, left = left, right = right, id = id } end
	if r.n == 0 then
		add("note", which == "all" and L["No disenchants on record yet."] or L["Nothing disenchanted this session yet."])
		return lines, r
	end
	add("head", L["Items Disenchanted"], tostring(r.n))
	if #r.byQuality > 0 then
		local parts = {}
		for _, b in ipairs(r.byQuality) do parts[#parts + 1] = ("%s%s|r %d"):format(hexOf(b.q), DE.QualityName(b.q), b.n) end
		add("row", table.concat(parts, ",  "))
	end
	add("gap")
	add("head", L["Materials Received"], r.ahOn and L["AH Value Now"] or nil)
	if #r.mats == 0 then add("note", L["None counted yet."]) end
	for _, m in ipairs(r.mats) do
		local mq = select(3, itemInfo(m.id)) or self.MAT_QUALITY[m.id] or 1
		add("row", ("%s%s|r x%d"):format(hexOf(mq), self.MatName(m.id), m.count), r.ahOn and (m.value and coins(m.value) or L["no price yet"]) or "-", m.id)
	end
	if r.ahOn and #r.mats > 1 then
		add("row", r.matsUnpriced > 0 and L["Total (%d with no price yet)"]:format(r.matsUnpriced) or L["Total"], coins(r.matsValue))
	end
	if not r.ahOn then add("note", L["AH values need Auctionator, Blackthornes Tradeskills or TradeSkillMaster."]) end
	local t = r.tracked
	if t and t.cn > 0 then
		add("gap")
		add("head", L["If You Had Sold Them Instead"])
		-- (1.11.0-beta5, B4-2) which disenchants the lines below count, when it isn't all of them
		if r.partial then add("note", L["Counted since 1.11: %d of your %d disenchants."]:format(t.cn, r.n)) end
		local unseen = t.n - t.cn
		if unseen > 0 then
			if r.partial then add("note", ns.LN("%d more since then gave no materials BagSmith saw.", "%d more since then gave no materials BagSmith saw.@many", unseen):format(unseen))
			elseif unseen == 1 then add("note", L["Counted: %d of %d disenchants. The other gave no materials BagSmith saw."]:format(t.cn, t.n))
			else add("note", L["Counted: %d of %d disenchants. The other %d gave no materials BagSmith saw."]:format(t.cn, t.n, unseen)) end
		end
		-- (1.11.0-beta6, B5-2) every auction house amount in this block is what the sale would leave you
		if r.ahOn and (t.ahN > 0 or t.matsKnown) then add("note", L["Auction house amounts here are after its %d%% cut."]:format(DE.DecimalHundredths(DE.AH_CUT))) end
		add("row", L["To a Vendor"], coins(t.vendor))
		if t.ahN > 0 then
			add("row", t.ahN < t.cn and L["At the Auction House (%d of %d had a price)"]:format(t.ahN, t.cn) or L["At the Auction House"], coins(t.ah))
			if t.ahU == 0 then add("row", L["Best of the Two"], coins(t.alt)) end
		end
		if t.matsKnown then add("row", L["Their Materials, Sold at the AH Now"], coins(t.matsNet)) end
		if r.pending then
			-- (B5-3) the last disenchant's loot may not all be in yet
			-- (2.0.0-beta8, Shweep: "yes update DE helper lang too") these three notes said "No winner yet" and "No winner named"
			add("note", L["Can't compare yet: a disenchant is still collecting its loot."])
		elseif t.gap then
			-- (B5-4) the saved record lost part of itself when it was read
			add("note", L["Can't compare: part of the saved record couldn't be read."])
		elseif t.ahU > 0 then
			-- the best sale isn't known for all of them: no Best of the Two, no winner (said where one could have been
			-- named: with no auction prices at all, the line above about AH values is the whole story)
			if r.ahOn then add("note", ns.LN("Can't compare: %d of these had no auction price when you disenchanted it.",
				"Can't compare: %d of these had no auction price when you disenchanted them.", t.ahU):format(t.ahU)) end
		elseif t.ahead then
			if t.ahead > 0 then add("row", L["Disenchanting Came Out Ahead By"], coins(t.ahead))
			elseif t.ahead < 0 then add("row", L["Selling Would Have Paid More By"], coins(-t.ahead))
			else add("row", L["Disenchanting and Selling Came Out Even"]) end
		end
	end
	local b = r.best
	if b then
		add("gap")
		add("head", L["Most Valuable Item Disenchanted"])
		local name = DE.PlainName(b.name) or DE.PlainName((itemInfo(b.id))) or ("Item " .. tostring(b.id))
		local worth = (b.ah and b.ah >= (b.vendor or 0)) and L["AH, after its cut, %s"]:format(coins(b.ah)) or L["Vendor %s"]:format(coins(b.vendor))
		add("row", ("%s%s|r"):format(hexOf(b.q or 1), name), worth, b.id)
	end
	return lines, r
end
local function resultRow(f, i)
	local R = f.results
	local r = R.rows[i]
	if r then return r end
	r = CreateFrame("Button", nil, R.child)
	r.left = r:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); r.left:SetPoint("LEFT", 0, 0); r.left:SetJustifyH("LEFT"); r.left:SetWordWrap(false)
	r.right = r:CreateFontString(nil, "OVERLAY", ns.Fonts:Name("GameFontHighlightSmall")); r.right:SetPoint("RIGHT", 0, 0); r.right:SetJustifyH("RIGHT"); r.right:SetWordWrap(false)
	r.left:SetPoint("RIGHT", r.right, "LEFT", -8, 0)
	-- (1.11.0-beta4, Shweep: "DE results page needs zebra lines or something") a faint band on every other line, as
	-- List view's rows and the Settings lists have: a label and its value sit a window's width apart
	r.stripe = r:CreateTexture(nil, "BACKGROUND")
	r.stripe:SetPoint("TOPLEFT", -4, 0); r.stripe:SetPoint("BOTTOMRIGHT", 4, 0)
	r.stripe:SetTexture("Interface\\Buttons\\WHITE8X8"); r.stripe:SetVertexColor(1, 1, 1, RESULT_STRIPE); r.stripe:Hide()
	r:SetScript("OnEnter", function(self)
		if self.id and ns.TooltipsOK() then GameTooltip:SetOwner(self, "ANCHOR_RIGHT"); GameTooltip:SetHyperlink("item:" .. self.id); GameTooltip:Show() end
	end)
	r:SetScript("OnLeave", function() if GameTooltip then GameTooltip:Hide() end end)
	R.rows[i] = r
	return r
end
function DE:PaintResults()
	local f = self.frame
	local R = f and f.results
	if not R then return end
	local which = self.resultsTab == "all" and "all" or "session"
	R.tabSession:SetActive(which == "session"); R.tabAll:SetActive(which == "all")
	local lines, res = self:ResultLines(which)
	-- (1.11.0-beta6, B5-3) a winner held back for a disenchant still collecting its loot: looked at again once that
	-- can no longer be so, should nothing else draw the view first
	if res and res.pending and not self.pendingLook and C_Timer and C_Timer.After then
		self.pendingLook = true
		C_Timer.After(self.LOOT_WINDOW + 0.2, function()
			DE.pendingLook = nil
			if DE.view == "results" and DE.frame and DE.frame:IsShown() then DE:Paint() end
		end)
	end
	local s = ns.Skins:Current()
	local rh = ns.Fonts and ns.Fonts:Grow(RESULT_ROW) or RESULT_ROW
	local width = math.max(100, (f:GetWidth() or W) - 24 - 26)
	R.child:SetWidth(width)
	local y, n = 0, 0
	local band = false   -- the banding starts over under each heading: its first line is plain
	for _, l in ipairs(lines) do
		if l.kind == "gap" then
			y = y + math.floor(rh / 2)
		else
			n = n + 1
			local r = resultRow(f, n)
			local head, note = l.kind == "head", l.kind == "note"
			if l.kind == "row" then band = not band else band = false end
			r.stripe:SetShown(l.kind == "row" and not band)
			local indent = head and 0 or 10
			r:ClearAllPoints(); r:SetPoint("TOPLEFT", R.child, "TOPLEFT", indent, -y); r:SetSize(width - indent, rh)
			r.left:SetText(l.left or ""); r.right:SetText(l.right or "")
			local c = head and s.heading or note and s.muted or s.text
			r.left:SetTextColor(unpack(c)); r.right:SetTextColor(unpack(head and s.heading or s.text))
			r.id, r.kind = l.id, l.kind
			r:EnableMouse(l.id ~= nil)
			r:Show()
			y = y + rh
		end
	end
	for i = n + 1, #R.rows do R.rows[i]:Hide() end
	R.shown = n
	R.child:SetHeight(math.max(10, y))
end
-- Results on or off (out of combat: the Helper doesn't change in combat), and its two tabs.
function DE:ShowResults(on)
	if InCombatLockdown() then return false end
	self.view = on and "results" or nil
	if self.frame and self.frame:IsShown() then
		if self.frame.results and on then self.frame.results.scroll:SetVerticalScroll(0) end
		self:Refresh()
	end
	return true
end
function DE:ToggleResults() return self:ShowResults(self.view ~= "results") end
function DE:SetResultsTab(which)
	self.resultsTab = which == "all" and "all" or "session"
	if self.view == "results" and self.frame and self.frame:IsShown() and not InCombatLockdown() then
		self.frame.results.scroll:SetVerticalScroll(0)
		self:PaintResults()
	end
end
-- (2.3.0-beta1, Shweep, of a long "All done." card: "for 2.3 - we also need to fix this overlap") The card hung from an
-- icon fixed 60 above the middle of its area, so a long one (four materials, the session line, See Results, held back
-- and Show Held Back) ran down over the Results, footer and Close row. Now the whole card, measured piece by piece in
-- the gaps DE:Paint sets, sits in the middle of its area; one too tall for it with the large icon goes without the icon,
-- and one too tall even then (the window at its smallest) lists its materials on a line together.
-- The pieces are measured (not read back from the screen), so it's right the first time it's drawn.
DE.EMPTY_ICON, DE.EMPTY_ICON_GAP, DE.EMPTY_BUTTON = 64, 10, 22
function DE:EmptyCardHeight(f, pieces, more, heldN, buttons)
	local function sh(fs) local t = fs:GetText(); if not t or t == "" then return 0 end return fs:GetStringHeight() or 0 end
	local h = sh(f.empty.head)
	if pieces then
		h = h + 8 + sh(f.empty.count)
		if pieces.value ~= "" then h = h + 6 + sh(f.empty.haul) + 8 + sh(f.empty.value)
		elseif pieces.haul ~= "" then h = h + 6 + sh(f.empty.haul) end
		if more then h = h + 12 + sh(f.empty.session) + 6 + self.EMPTY_BUTTON end
		h = h + 16 + sh(f.empty.line)
	else
		h = h + 6 + sh(f.empty.line)
	end
	if heldN > 0 then h = h + 8 + sh(f.empty.held) + 8 + self.EMPTY_BUTTON end
	if buttons then h = h + 10 + self.EMPTY_BUTTON end
	return h
end
function DE:PlaceEmptyCard(f, pieces, more, heldN, buttons)
	local h = self:EmptyCardHeight(f, pieces, more, heldN, buttons)
	local room = f.empty:GetHeight() or 0
	if room <= 0 then room = (f:GetHeight() or 0) - 56 - 44 end
	local withIcon = h + self.EMPTY_ICON + self.EMPTY_ICON_GAP
	local icon = withIcon <= room
	if icon then h = withIcon
	elseif h > room and pieces and (pieces.haul or ""):find("\n", 1, true) then
		-- still too tall without it (the window at its smallest): the materials on a line together, not one per line
		f.empty.haul:SetText((pieces.haul:gsub("\n", ", ")))
		h = self:EmptyCardHeight(f, pieces, more, heldN, buttons)
	end
	local top = math.max(0, math.floor((room - h) / 2))
	f.empty.icon:SetShown(icon)
	f.empty.icon:ClearAllPoints(); f.empty.head:ClearAllPoints()
	if icon then
		f.empty.icon:SetPoint("TOP", f.empty, "TOP", 0, -top)
		f.empty.head:SetPoint("TOP", f.empty.icon, "BOTTOM", 0, -self.EMPTY_ICON_GAP)
	else
		f.empty.icon:SetPoint("TOP", f.empty, "TOP", 0, 0)
		f.empty.head:SetPoint("TOP", f.empty, "TOP", 0, -top)
	end
	f.empty.placed = { height = h, room = room, top = top, icon = icon }   -- (for the tests)
end
function DE:Paint()
	-- (1.6.0-beta6, the beta5 audit's F2) every repaint, from any caller (a row click, materials arriving by chat, a
	-- resize), waits for combat's end: the item panel is the secure button's parent and showing or hiding it is blocked
	-- then. What arrived is still counted (DE:Tally); the list repaints from a fresh look when combat ends.
	if InCombatLockdown() then self.refreshPending = true; return end
	local f = self:Frame()
	-- (1.11.0-beta3) the Results view: the list and everything about it put away, the results in their place
	local results = self.view == "results"
	f.results:SetShown(results); f.resultsBtn:SetActive(results); f.footer:SetShown(not results)
	if results then
		f.empty:Hide(); f.scroll:Hide(); f.cur:Hide(); f.sub:Hide(); f.heldLine:Hide(); f.heldInfo:Hide(); f.refresh:Hide(); f.status:Hide()
		for _, h in ipairs(f.heads) do h:Hide() end
		self:PaintResults()
		return
	end
	local entries = self.entries or {}
	-- (1.11.0-beta6) the panel shows the armed piece, or a held-back row being looked at (never armed); the list has
	-- the held-back rows under the offered ones while they are shown
	local cur = self.current or self.viewing
	local heldRows = self.showHeld and self.heldEntries or NO_OFFER
	local ahOn = ns.AH and ns.AH:Available()
	-- nothing to consider: the empty card instead of the panel, headers and list
	local empty = #entries == 0 and #heldRows == 0
	f.empty:SetShown(empty)
	for _, h in ipairs(f.heads) do h:SetShown(not empty) end
	f.scroll:SetShown(not empty)
	if empty then
		f.cur:Hide()
		for _, r in ipairs(f.rows) do r:Hide() end
		local head, line, pieces = self:EmptyWords()
		f.empty.head:SetText(head); f.empty.line:SetText(line or "")
		f.empty.count:SetText(pieces and pieces.count or ""); f.empty.haul:SetText(pieces and pieces.haul or ""); f.empty.value:SetText(pieces and pieces.value or "")
		-- without a haul the set-aside line sits right under the headline
		f.empty.line:ClearAllPoints()
		-- (1.11.0-beta4) the session's line and See Results come between the haul and what was set aside
		local more = pieces and pieces.session
		f.empty.session:SetShown(more ~= nil); f.empty.results:SetShown(more ~= nil)
		if pieces then
			local under = (pieces.value ~= "" and f.empty.value) or (pieces.haul ~= "" and f.empty.haul) or f.empty.count
			if more then
				f.empty.session:SetText(more)
				f.empty.session:ClearAllPoints(); f.empty.session:SetPoint("TOP", under, "BOTTOM", 0, -12)
				f.empty.results:ClearAllPoints(); f.empty.results:SetPoint("TOP", f.empty.session, "BOTTOM", 0, -6)
				under = f.empty.results
			end
			f.empty.line:SetPoint("TOP", under, "BOTTOM", 0, -16)
		else f.empty.line:SetPoint("TOP", f.empty.head, "BOTTOM", 0, -6) end
		f.sub:Hide()
		local heldN = self.held and self.held.total or 0
		f.empty.held:SetShown(heldN > 0); f.empty.heldInfo:SetShown(heldN > 0); f.empty.heldShow:SetShown(heldN > 0)
		local below = f.empty.line
		if heldN > 0 then
			f.empty.held:ClearAllPoints(); f.empty.held:SetPoint("TOP", f.empty.line, "BOTTOM", 0, -8)
			f.empty.held:SetText(L["%d held back"]:format(heldN))
			f.empty.heldInfo:ClearAllPoints(); f.empty.heldInfo:SetPoint("LEFT", f.empty.held, "RIGHT", 4, 0)
			f.empty.heldShow:ClearAllPoints(); f.empty.heldShow:SetPoint("TOP", f.empty.held, "BOTTOM", 0, -8)   -- (1.11.0-beta6; beta7: centred under the count)
			below = f.empty.heldShow
		end
		local skipped, never = self:SkippedCount(), self:NeverCount()
		f.empty.skipped:SetShown(skipped > 0)
		f.empty.never:SetShown(never > 0)
		f.empty.never:ClearAllPoints()
		if skipped > 0 then f.empty.never:SetPoint("LEFT", f.empty.skipped, "RIGHT", 6, 0) else f.empty.never:SetPoint("TOP", below, "BOTTOM", 0, -10) end
		if skipped > 0 and never > 0 then f.empty.skipped:ClearAllPoints(); f.empty.skipped:SetPoint("TOP", below, "BOTTOM", -58, -10) elseif skipped > 0 then f.empty.skipped:ClearAllPoints(); f.empty.skipped:SetPoint("TOP", below, "BOTTOM", 0, -10) end
		self:PlaceEmptyCard(f, pieces, more, heldN, skipped > 0 or never > 0)
	end
	local skippedNow = self:SkippedCount()
	f.refresh:SetShown(skippedNow > 0)
	-- (2.3.0-beta1, the plain-words pass, batch 1 #7)
	f.refresh.tip = L["Bring back skipped items (%d skipped this session)"]:format(skippedNow)
	-- the current item
	if cur then
		f.cur:Show()
		f.cur.icon:SetTexture(cur.rec.icon)
		f.cur.hover.entry = cur   -- (2.3.0-beta3) its tooltip is this item's
		f.cur.name:SetText(cur.name or ""); f.cur.name:SetTextColor(qcolor(cur.quality))
		f.cur.values:SetText(L["Vendor %s   AH %s   Mats %s"]:format(self:ValueText(cur.vendor, "vendor"), self:ValueText(cur.ah, "ah", cur), self:ValueText(cur.mats, "mats", cur)))
		local vt = self.VERDICT_TEXT[cur.verdict] or ""
		if cur.verdict == "de" and self:Leveling() then vt = L["%s (for leveling)"]:format(vt) end   -- (1.6.0-beta8)
		if cur.basis then vt = vt .. "  " .. (cur.basis == "yours" and L["(from %d of your results)"]:format(cur.n or 0) or L["(DE estimate)"]) end
		-- (2.7.3) no recommendation without a price: nothing on this line (it was "No price yet for <material>"); the ?
		-- on the line above says so, and the item's tooltip names what is missing
		if cur.verdict == "unknown" then vt = "" end
		-- (1.11.0-beta6) a held-back row says why in place of the recommendation; a piece the player offered says so
		local isHeld = cur.held ~= nil
		if isHeld then vt = L["Held back: %s"]:format(self.HELD_INFO[cur.held] and self.HELD_INFO[cur.held].text or cur.held)
		elseif cur.offered then
			local base = cur.verdict ~= "unknown" and self.VERDICT_TEXT[cur.verdict] or ""
			vt = (base ~= "" and base .. "  " or "") .. L["(offered by you: %s)"]:format(cur.offered)
		end
		f.cur.verdict:SetText(vt)
		-- (2.7.5) under it, why it isn't Disenchant when that would pay more; not when the line above took two (the tooltip has it)
		local two = f.cur.verdict.GetNumLines and (f.cur.verdict:GetNumLines() or 1) > 1
		f.cur.why:SetText(two and "" or self:WhyLine(cur))
		local b = self:Button()
		f.offer:SetShown(isHeld); f.unoffer:SetShown(not isHeld and cur.offered ~= nil); f.never:SetShown(not isHeld and cur.offered == nil)
		f.skip:ClearAllPoints(); f.skip:SetPoint("LEFT", isHeld and f.offer or b, "RIGHT", 6, 0)
		if isHeld then
			local how, cant = self:CanOffer(cur)
			ns.View.GlobalOff(f.offer, not how, L["Disenchant Anyway"], cant, false)
		end
		local lines, head, likelyBasis, _, parts = self:LikelyLines(cur.rec)
		f.cur.likelyHead:SetText(L["Likely results"])
		-- (1.7.3-beta5) one row per material, its name a link to the item's tooltip; the plain line only says there's no table
		-- (1.8.0) or, for an item with no table that's learning from your results, how far along it is
		f.cur.likely:SetText(not lines and L["No table for this item."] or likelyBasis == "learning" and lines[1] or "")
		self:PaintLikely(parts)
		f.cur.basis:SetText(head and ns.Capital(head) or "")
		f.cur.rule:Show(); f.cur.likelyHead:Show(); f.cur.likely:Show(); f.cur.basis:Show(); f.cur.info:SetShown(head ~= nil)
		f.junk:SetShown(not isHeld and cur.verdict == "vendor" and ns.Junk ~= nil and not ns.Junk:Marked(cur.itemID))   -- never a nudge toward junking something the AH pays for
	else
		f.cur:Hide()
	end
	-- the list: the offered pieces, then (1.11.0-beta6) the held-back ones, the reason where the recommendation is.
	-- (1.11.0-beta7, Shweep, from the game: "not sure dimming the held back is a good call, can be hard to read ...
	-- the button in header is hard to find, end of the reg list would possibly be better ... can we better
	-- differentiate reg list from held back items?") After the offered rows comes a band, "Held Back (N)", there
	-- whenever anything is held back: a rule above it, a chevron, and Show or Hide at its right end; the band is the
	-- switch. Under it, while shown, the held-back rows at full strength, each with a lock where an offered row has
	-- its selection ring and its reason in amber.
	local heldCount = self.held and self.held.total or 0
	local shown = {}
	for _, e in ipairs(entries) do shown[#shown + 1] = e end
	if heldCount > 0 and not empty then
		shown[#shown + 1] = { heading = true }
		for _, e in ipairs(heldRows) do shown[#shown + 1] = e end
	end
	for i, e in ipairs(shown) do
		local r = row(f, i)
		if e.heading then
			r.entry, r.heading = nil, true
			for c = 1, #r.cells do r.cells[c]:SetText("") end
			r.cells[2]:SetText(L["Held Back (%d)"]:format(heldCount)); r.cells[2]:SetTextColor(1, 0.82, 0)
			r.cells[6]:SetText(self.showHeld and L["Hide"] or L["Show"]); r.cells[6]:SetTextColor(1, 0.82, 0)
			r.chev:SetTexture(self.showHeld and "Interface\\AddOns\\BagSmith\\Media\\ui-chev-down.tga" or "Interface\\AddOns\\BagSmith\\Media\\ui-chev-right.tga")
			r.chev:Show(); r.band:Show(); r.rule:Show()
			r.lock:Hide(); r.dot:Hide(); r.hl:Hide(); r.dotFill:Hide()
		else
			r.entry, r.heading = e, nil
			r.cells[1]:SetText("")
			r.cells[2]:SetText(e.name or ""); r.cells[2]:SetTextColor(qcolor(e.quality))
			r.cells[3]:SetText(self:ValueText(e.vendor, "vendor"))
			r.cells[4]:SetText(self:ValueText(e.ah, "ah", e))
			r.cells[5]:SetText(self:ValueText(e.mats, "mats", e))
			r.cells[6]:SetText(e.held and (self.HELD_INFO[e.held] and self.HELD_INFO[e.held].short or L["Held back"]) or self.VERDICT_TEXT[e.verdict] or "")
			if e.held then r.cells[6]:SetTextColor(1, 0.6, 0.25) else r.cells[6]:SetTextColor(1, 1, 1) end
			r.chev:Hide(); r.band:Hide(); r.rule:Hide()
			r.lock:SetShown(e.held ~= nil); r.dot:SetShown(e.held == nil)
			-- (1.11.0-beta8, Shweep: "have the lock be white or something and then colored when selected")
			if e == cur then r.lock:SetVertexColor(1, 0.82, 0) else r.lock:SetVertexColor(1, 1, 1) end
			r.hl:SetShown(e == cur); r.dotFill:SetShown(e == cur and e.held == nil)
		end
		r:SetAlpha(1)
		r:Show()
	end
	for i = #shown + 1, #f.rows do f.rows[i]:Hide() end
	f.child:SetHeight(math.max(10, #shown * ROW))
	-- the words at the top and bottom
	local known, skill = self:Known(), self:Skill()
	f.sub:SetShown(not empty)
	if not known then
		-- (2.3.0-beta1, the plain-words pass, batch 1 #12)
		f.sub:SetText(L["This character can't disenchant. Disenchanting comes with the Enchanting profession."])
	else
		f.sub:SetText(ns.LN("%d item to consider.", "%d items to consider.", #entries):format(#entries) .. (skill and ("  " .. L["Enchanting skill %d."]:format(skill)) or ""))
	end
	local heldN = self.held and self.held.total or 0
	f.heldLine:SetShown(heldN > 0 and not empty); f.heldInfo:SetShown(heldN > 0 and not empty)
	if heldN > 0 then
		f.heldLine:ClearAllPoints(); f.heldLine:SetPoint("LEFT", f.sub, "LEFT", (f.sub:GetStringWidth() or 120) + 10, 0)
		f.heldLine:SetText(L["%d held back"]:format(heldN))
		f.heldInfo:ClearAllPoints(); f.heldInfo:SetPoint("LEFT", f.heldLine, "LEFT", (f.heldLine:GetStringWidth() or 60) + 4, 0)
		f.heldInfo.title = L["Not offered"]; f.heldInfo.lines = ns.Why:Lines(self.held)
		f.empty.heldInfo.title = L["Not offered"]; f.empty.heldInfo.lines = f.heldInfo.lines
	end
	local notes = {}
	if empty then f.status:SetText(""); f.status:Hide(); return end
	-- (2.3.0-beta1, the plain-words pass, batch 1 #13)
	if not ahOn then notes[#notes + 1] = L["Without Auctionator, Blackthornes Tradeskills or TradeSkillMaster, the helper only knows vendor prices, so it won't recommend anything."] end
	-- (2.3.0-beta1, the plain-words pass, batch 1 #14)
	if GetCVar and (GetCVar("autoLootDefault") == "0" or GetCVar("autoLootDefault") == nil) then notes[#notes + 1] = L["Auto Loot is off, so take the materials from the loot window after each disenchant."] end
	-- (1.11.0-beta4, Shweep: "can we somehow explain both") this sitting is "just now", since login is "this
	-- session"; the second is only said when it is more than the first
	do
		local just, sess = self:JustNow()
		if just > 0 and sess > just then notes[#notes + 1] = L["%d disenchanted just now, %d this session."]:format(just, sess)
		elseif sess > 0 then notes[#notes + 1] = L["%d disenchanted this session."]:format(sess) end
	end
	-- (1.6.0-beta8) while leveling: how far to the next rank, and what that changes
	do
		local leveling, rank, cap = self:Leveling()
		if leveling and ahOn then
			notes[#notes + 1] = (rank and cap and rank < cap) and L["Leveling Enchanting (%d of %d): disenchanting is favored."]:format(rank, cap)
				or L["Leveling Enchanting: disenchanting is favored."]   -- (1.6.0-beta10, Shweep's wording)
		end
	end
	f.status:SetText(table.concat(notes, "  "))
	f.status:SetShown(#notes > 0)
end

function DE:Refresh()
	-- (1.5.7, C2) In combat the helper doesn't repaint, open or closed as far as the player can tell: its item panel is the
	-- secure button's parent, protected too, and showing or hiding it is blocked then. It repaints from a fresh look when
	-- combat ends (PLAYER_REGEN_ENABLED).
	if InCombatLockdown() then self.refreshPending = true; return end
	self.refreshPending = nil
	local f = self:Frame()
	-- (1.6.0-beta6, the beta5 audit's F3) armed only while the helper is really open: shown, not closed-in-combat, turned
	-- on. A refresh queued before a close (combat's end runs both) leaves a closed helper disarmed.
	if not self:IsOpen() then self:Arm(nil); return end
	-- (1.11.0-beta3) the Results view is up: the item panel is put away, so nothing is armed behind it
	-- (1.11.0-beta7, B6-1) and a question asked on the list doesn't wait behind it
	if self.view == "results" then self:DropQuestion(); self:Arm(nil); self:Paint(); return end
	self.entries = self:Entries()
	-- (1.10.0-beta14, the re-audit's R5) pieces waiting for ItemTree: the open Helper looks again by itself in a few
	-- seconds, and keeps doing so while any wait
	if self.held and self.held.by.itemtreewait and #self.held.by.itemtreewait > 0 and ns.ItemTree and ns.ItemTree.RetrySoon then
		ns.ItemTree:RetrySoon("disenchant", function() if ns.db and ns.db.deEnabled and DE.frame and DE.frame:IsShown() then DE:Refresh() end end)
	end
	-- the current item: keep it if it is still there, else the first
	-- (1.11.0-beta6) "it" is the piece the panel was on: the armed one, or a held-back row being looked at, or the
	-- piece just offered or taken back. Found among the offered pieces it is armed; found only among the held-back
	-- rows it is looked at and nothing is armed.
	local want = self.wantPiece or self.current or self.viewing
	self.wantPiece, self.viewing = nil, nil
	local keep, keepHeld
	if want then
		for _, e in ipairs(self.entries) do if e.bag == want.bag and e.slot == want.slot and e.itemID == want.itemID then keep = e end end
		if not keep then
			for _, e in ipairs(self.heldEntries or {}) do if e.bag == want.bag and e.slot == want.slot and e.itemID == want.itemID then keepHeld = e end end
		end
	end
	-- (1.5.7, D1) nothing armed when Disenchant isn't known (the profession was dropped)
	if keepHeld then self:Arm(nil); self.viewing = keepHeld
	elseif self:Known() then self:Arm(keep or self.entries[1]) else self:Arm(nil) end
	-- nothing offered and the held-back rows showing: the panel looks at the first of them
	if not self.current and not self.viewing and self.heldEntries and self.heldEntries[1] then self.viewing = self.heldEntries[1] end
	-- (1.11.0-beta7, B6-1) a question stands only while the panel is still on the row it was asked about
	if self.askFn and not (self.viewing and self:HeldNow(self.asked) == self.viewing) then self:DropQuestion() end
	self:Paint()
end

function DE:Show()
	-- (2.0.0-beta8) "Settings > Disenchant Helper": the page has been one of its own, under Helpers, since 2.0.0-beta1;
	-- this still sent the player to Settings > Automations > Disenchant Helper
	if not (ns.db and ns.db.deEnabled) then ns:Print(L["Turn on the Disenchant Helper in Settings > Disenchant Helper first."]); return end
	-- (1.5.6) closed in combat as far as the player can tell, and wanted again: it comes back as it was
	if self.frame and self.frame.bsSoftClosed then self:Restore(); return end
	-- in combat the game won't let a protected window be shown or moved: it doesn't open (or move) until combat ends
	if InCombatLockdown() then
		if not (self.frame and self.frame:IsShown()) then ns:Print(L["The Disenchant Helper can't open during combat."]) end
		return
	end
	local f = self:Frame()
	f:ClearAllPoints()
	local size = ns.db.deSize
	if type(size) == "table" and tonumber(size[1]) and tonumber(size[2]) then f:SetSize(math.max(self.MIN_W, size[1]), math.max(self.MIN_H, size[2])) end
	local pos = ns.db.dePos
	if type(pos) == "table" and pos[1] then f:SetPoint(pos[1], UIParent, pos[3] or pos[1], pos[4] or 0, pos[5] or 0)
	else
		-- beside the bags window when it is open: to its left with a gap, or its right when there is no room
		-- beside the bags window, in screen coordinates (never anchored to the bags window itself: a frame anchored to
		-- another frame leaps when it is dragged or sized)
		local main = ns.Window and ns.Window.main and ns.Window.main.frame
		local mLeft, mTop, mRight = main and main:IsShown() and main.GetLeft and main:GetLeft(), main and main.GetTop and main:GetTop(), main and main.GetRight and main:GetRight()
		-- GetLeft and friends answer in the bags window's own scale; the helper hangs on UIParent at its scale
		local k = 1
		if mLeft and mTop and mRight then
			local ms = main.GetEffectiveScale and main:GetEffectiveScale() or 1
			local hs = f.GetEffectiveScale and f:GetEffectiveScale() or 1
			if ms ~= hs and hs > 0 then k = ms / hs; mLeft, mTop, mRight = mLeft * k, mTop * k, mRight * k end
		end
		if mLeft and mTop and mRight then
			local gap, w = 12, f:GetWidth()
			-- (2.0.0-beta10, Shweep: "it doesn't respect tabs being on that side") the bags' tabs can stand on their left
			-- or right edge, outside the window: the helper opens past them, and counts them when it looks for room
			local W = ns.Window.main
			local pastL = (W.TabsPast and W:TabsPast("left") or 0) * k
			local pastR = (W.TabsPast and W:TabsPast("right") or 0) * k
			if mLeft - pastL - gap - w >= 0 then f:SetPoint("TOPRIGHT", UIParent, "BOTTOMLEFT", mLeft - pastL - gap, mTop)
			else f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", mRight + pastR + gap, mTop) end
		else f:SetPoint("CENTER", UIParent, "CENTER", 0, 60) end
	end
	self.skipped = self.skipped or {}
	self.view = nil   -- (1.11.0-beta3) it opens on the list
	self.offered, self.viewing, self.wantPiece = nil, nil, nil   -- (1.11.0-beta6) an offer lasts while the Helper stays open
	self:DropQuestion()   -- (1.11.0-beta7, B6-1) and a question asked before this opening is not this opening's
	f:Show()
	self:Refresh()
end
-- (1.6.0-beta7, R2) a skin change held during combat, applied now
function DE:SkinNow()
	if not (self.skinPending and self.frame and self.skinHelper) or InCombatLockdown() then return end
	self.skinPending = nil
	self.skinHelper(self.frame)
end
-- (1.6.0-beta6) open as far as the player can tell: shown, not closed in combat, and the helper turned on
function DE:IsOpen()
	local f = self.frame
	return f ~= nil and f:IsShown() and not f.bsSoftClosed and ns.db ~= nil and ns.db.deEnabled == true
end
function DE:Toggle() if self.frame and self.frame:IsShown() and not self.frame.bsSoftClosed then self:Close() else self:Show() end end

-- (1.5.6) Closing the helper. Its secure Disenchant button makes the window protected, and in combat the game won't let an
-- addon hide it (Shweep: it couldn't be closed in combat). So in combat it closes as far as the player can tell: fully
-- see-through, its click shield off, everything clickable that BagSmith owns switched off (the window takes no clicks
-- itself, see DE:Frame), the Disenchant button already hidden by its combat guard; it finishes closing when combat ends.
-- A helper the game doesn't count as protected just closes.
local function eachChild(f, fn) for _, c in ipairs({ f:GetChildren() }) do fn(c); eachChild(c, fn) end end
local function setMouse(f, on)
	eachChild(f, function(c)
		if c.IsProtected and c:IsProtected() then return end   -- (the secure button: its guard hides it in combat)
		if not on then
			if not c.bsMouseOff and c.EnableMouse then
				c.bsMouseWas = not c.IsMouseEnabled or c:IsMouseEnabled()
				c.bsMouseOff = true; c:EnableMouse(false)
			end
			-- (1.5.7) and the wheel, so an invisible list can't take wheel input (the audit's advisory)
			if not c.bsWheelOff and c.EnableMouseWheel then
				c.bsWheelWas = not c.IsMouseWheelEnabled or c:IsMouseWheelEnabled()
				c.bsWheelOff = true; c:EnableMouseWheel(false)
			end
		else
			if c.bsMouseOff then c.bsMouseOff = nil; c:EnableMouse(c.bsMouseWas ~= false) end
			if c.bsWheelOff then c.bsWheelOff = nil; c:EnableMouseWheel(c.bsWheelWas ~= false) end
		end
	end)
end
local function syncEscape(f, shown)
	local p = f.bsEscape
	if p then p.syncing = true; p:SetShown(shown); p.syncing = nil end
end
function DE:Close()
	local f = self.frame
	if not (f and f:IsShown()) or f.bsSoftClosed then return end
	self:DropQuestion()   -- (1.11.0-beta7, B6-1) closed, in combat or out: its question goes with it
	if InCombatLockdown() and f.IsProtected and f:IsProtected() then
		f.bsSoftClosed = true
		f:SetAlpha(0)
		if f.bsShield then f.bsShield:Hide() end
		setMouse(f, false)
		syncEscape(f, false)
		ns:Safely("de:close", function() DE:FinishClose() end)
		return
	end
	f:Hide()
end
-- after combat: really hide it (then AfterClose makes it whole again for next time)
function DE:FinishClose() local f = self.frame; if f and f.bsSoftClosed and f:IsShown() then f:Hide() end end
function DE:AfterClose()
	local f = self.frame
	if f and f.bsSoftClosed and not f:IsShown() then
		f.bsSoftClosed = nil
		f:SetAlpha(1)
		setMouse(f, true)
	end
end
-- wanted again before combat ended: as it was, faded like the other windows, Escape working again
function DE:Restore()
	local f = self.frame
	if not (f and f.bsSoftClosed) then return end
	f.bsSoftClosed = nil
	ns:Safely("de:close", function() end)   -- the close waiting for combat's end is called off
	setMouse(f, true)
	ns:ApplyCombatFade(InCombatLockdown())
	syncEscape(f, true)
end

------------------------------------------------------------------------
-- Events
------------------------------------------------------------------------
ns:OnSignal("ADDON_READY", function()
	ns:On("GET_ITEM_INFO_RECEIVED", function(id) DE:OnItemInfo(id) end)   -- (1.8.0-beta4) names that were still loading
	ns:On("UNIT_SPELLCAST_SUCCEEDED", function(unit, _, spellID) DE:OnSpellSucceeded(unit, spellID) end)
	-- (2.7.0-beta6) a cast outside the Helper's own button: which piece it is on
	ns:On("UNIT_SPELLCAST_SENT", function(unit, target, _, spellID) DE:OnCastSent(unit, target, spellID) end)
	ns:On("UNIT_SPELLCAST_START", function(unit, _, spellID) DE:OnCastStart(unit, spellID) end)
	ns:On("ITEM_LOCK_CHANGED", function() DE:OnLockChanged() end)
	ns:On("UNIT_SPELLCAST_FAILED", function(unit, _, spellID) DE:OnCastFailed(unit, spellID) end)
	ns:On("UNIT_SPELLCAST_INTERRUPTED", function(unit, _, spellID) DE:OnCastFailed(unit, spellID) end)
	ns:On("UNIT_SPELLCAST_FAILED_QUIET", function(unit, _, spellID) DE:OnCastFailed(unit, spellID) end)   -- (2.7.0-beta6) a cast that ended without a word
	ns:On("LOOT_OPENED", function() DE:OnLootOpened() end)
	ns:On("LOOT_READY", function() DE:OnLootOpened() end)
	ns:On("LOOT_CLOSED", function() DE:OnLootClosed() end)
	ns:On("CHAT_MSG_LOOT", function(msg) DE:OnLootChat(msg) end)
	ns:On("SKILL_LINES_CHANGED", function() if DE.frame and DE.frame:IsShown() then DE:Refresh() end end)
	-- a favorite or a gear set changing re-judges the list at once (the armed item included)
	ns:On("EQUIPMENT_SETS_CHANGED", function() if DE.frame and DE.frame:IsShown() then ns:NextFrame("de:sets", function() DE:Refresh() end) end end)
	-- the list follows the scanner's own word that the bags changed (the raw bag event precedes the rescan); it never waits on loot
	ns:OnSignal("ITEMS_CHANGED", function()
		-- (1.11.0-beta7, the beta6 re-audit's B6-3) Until now a cast whose item had left its slot was closed a second
		-- later, here, and a loot line arriving after that, still inside the cast's own five seconds, was dropped
		-- while Results named a winner. A cast now stays open for its loot until the loot window closes
		-- (LOOT_CLOSED) or its five seconds pass (DE:OnLootChat, DE:Results), whichever comes first. What may be
		-- counted for it is unchanged: only what DE:Attributable admits.
		-- (1.11.0-beta8, B7-1) When the item left is noted, for the limit a "You receive item" receipt keeps
		-- (DE:OnLootChat) and for /bs debug.
		local c = DE.castOpen
		if c and c.entry and not c.goneAt then
			local C = C_Container
			local info = C and C.GetContainerItemInfo and C.GetContainerItemInfo(c.entry.bag, c.entry.slot)
			if not (type(info) == "table" and info.itemID == c.entry.itemID) then
				c.goneAt = GetTime()
				ns:Debug("Disenchant Helper: the item left its slot at +%.1fs", c.goneAt - c.at)
			end
		end
		if DE.frame and DE.frame:IsShown() then DE:Refresh() end
	end)
	-- combat over: re-arm from a fresh look (the state driver only disarms) (1.4.0-beta6: also when something was armed)
	-- (1.6.0-beta6, F4) combat starting mid-move or mid-resize: finished now while the game still allows it, else at its end
	ns:On("PLAYER_REGEN_DISABLED", function()
		DE:DropQuestion()   -- (1.11.0-beta7, B6-1)
		local f = DE.frame
		if f and (f.bsMoving or f.bsSizing) then
			if f.bsSizing then DE:EndOutline() end   -- (1.7.3-beta4) the outline (not protected) ends now either way
			if InCombatLockdown() then ns:Safely("de:gesture", function() DE:FinishGesture() end) else DE:FinishGesture() end
		end
	end)
	ns:On("PLAYER_REGEN_ENABLED", function() DE:SkinNow() end)   -- (1.6.0-beta7, R2) before the refresh below
	-- (1.8.0-beta16, audit F2) a Text Size change made in combat: the panel and the list below it laid out once, now
	ns:On("PLAYER_REGEN_ENABLED", function()
		if not DE.layoutAfterCombat then return end
		DE.layoutAfterCombat = nil
		if DE.frame then DE:Layout() end
	end)
	ns:On("PLAYER_REGEN_ENABLED", function() if DE.refreshPending or DE.armPending ~= nil or DE.current ~= nil or (DE.frame and DE.frame:IsShown()) then DE:Refresh() end end)
end)
-- (1.5.7, C1) Turned off, by its setting or by switching to a profile where it's off (that signal has no key): the
-- helper closes through the combat-safe close and is disarmed (now, or when combat ends; Arm refuses while off).
function DE:Reconcile()
	if ns.db and ns.db.deEnabled then return end
	self:DropQuestion()
	if self.frame and self.frame:IsShown() and not self.frame.bsSoftClosed then self:Close() end
	self.current = nil
	-- only a button that exists can be armed: building it here, before its window, would build the window around a
	-- second one
	if self.button then self:Arm(nil) end
end
-- (1.6.0-beta6, the beta5 audit's F1) the source of auction prices changed (the setting, or a price addon loading): an open
-- helper repaints its values and recommendations from it (in combat, when combat ends)
ns:OnSignal("PRICE_SOURCE_CHANGED", function()
	if ns.db and ns.db.deEnabled and DE.frame and DE.frame:IsShown() then DE:Refresh() end
end)
-- (1.10.0-beta13) ItemTree became ready: what waited under "couldn't be checked" is asked about again
ns:OnSignal("ITEMTREE_READY", function() if ns.db and ns.db.deEnabled and DE.frame and DE.frame:IsShown() then DE:Refresh() end end)
-- (1.10.0-beta14, R5) or said its answers changed
ns:OnSignal("ITEMTREE_CHANGED", function() if ns.db and ns.db.deEnabled and DE.frame and DE.frame:IsShown() then DE:Refresh() end end)
ns:OnSignal("SETTINGS_CHANGED", function(key)
	if key == nil or key == "deEnabled" then DE:Reconcile() end
	if (key == nil or key == "deMargin" or key == "deAhMargin" or key == "deLeveling" or key == "deIncludeEpics" or key == "deSkipRefundable" or key == "marks" or key == "deHoldItemTree" or key == "deHoldPawn") and ns.db and ns.db.deEnabled and DE.frame and DE.frame:IsShown() then DE:Refresh() end
	if (key == nil or key == "deEnabled") and ns.Window and ns.Window.main and ns.Window.main.RefreshToolbar then ns.Window.main:RefreshToolbar() end
end)

------------------------------------------------------------------------
-- The offer: a character with Enchanting is asked once whether to add the helper
------------------------------------------------------------------------
-- Add Now turns the helper on (the toolbar button appears); Ask Later asks again next session; Don't Ask
-- Again is remembered for the character and can be undone on the settings page.
-- (2.0.0-beta35, Shweep: "If you are a new player and have enchanting does Quick Setup and the Enchanter prompt compete
-- with each other?" They did: Quick Setup opens the bags, and the offer opened over it a moment later.) One window at a
-- time, in this order: Quick Setup, What's New, this offer. While either of the others is open the offer waits for the
-- next time the bags open; Quick Setup opening puts away an offer already showing (DE:Withdraw), unanswered. Quick
-- Setup's Helpers step left with Next and the helper off answers it on this character (cdb.deOfferSetup), as Don't Ask
-- Again does, and Settings > Disenchant Helper > Helper Opt-In says so, with Ask Again.
function DE:OfferDue()
	if not (ns.db and ns.cdb) then return false end
	if ns.db.deEnabled then return false end
	if ns.cdb.deOfferDeclined or ns.cdb.deOfferSetup then return false end
	if self.offeredThisSession then return false end
	if ns.QuickSetup and ns.QuickSetup.IsOpen and ns.QuickSetup:IsOpen() then return false end
	if ns.WhatsNew and ns.WhatsNew.IsOpen and ns.WhatsNew:IsOpen() then return false end
	if InCombatLockdown and InCombatLockdown() then return false end
	if ns.atBank or (ns.ui and (ns.ui.atVendor or ns.ui.owner)) then return false end
	return self:Known()
end
function DE:OfferFrame()
	local f = self.offer
	if f then return f end
	f = CreateFrame("Frame", "BagSmithDisenchantOffer", UIParent, "BackdropTemplate")
	f.ctlBack = function() DE:OfferAnswer("later"); return true end   -- (2.5.0-beta14) B is Ask Later, as Escape is
	f.ctlBackWord = function() return L["Ask Later"] end   -- (2.5.0-beta19) and its strip says so
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta14) with a controller: handed over like the other windows
	f:SetSize(440, 148); f:SetFrameStrata("DIALOG"); f:SetClampedToScreen(true); f:EnableMouse(true)
	if f.SetToplevel then f:SetToplevel(true) end
	f:SetMovable(true); f:RegisterForDrag("LeftButton"); f:SetScript("OnDragStart", f.StartMoving); f:SetScript("OnDragStop", f.StopMovingOrSizing)
	f.closeX = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Ask Later"], function() DE:OfferAnswer("later") end)
	ns.WindowCloseIcon(f.closeX)   -- (2.0.0-beta19) the larger X every window's close button wears
	f.closeX:SetSize(18, 18); f.closeX:SetPoint("TOPRIGHT", -10, -10)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge"); f.title:SetPoint("TOPLEFT", 16, -14); f.title:SetText(L["Disenchant Helper"])
	-- the icon at the left with a rule beside it, the text to the right
	f.icon = f:CreateTexture(nil, "ARTWORK"); f.icon:SetSize(40, 40); f.icon:SetPoint("TOPLEFT", 20, -44); f.icon:SetTexture("Interface\\AddOns\\BagSmith\\Media\\ui-disenchant-large.tga")
	f.rule = f:CreateTexture(nil, "ARTWORK"); f.rule:SetWidth(1); f.rule:SetPoint("TOPLEFT", 74, -42); f.rule:SetPoint("BOTTOMLEFT", 74, 44); f.rule:SetColorTexture(1, 1, 1, 0.15)
	f.text = f:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); f.text:SetPoint("TOPLEFT", 86, -42); f.text:SetPoint("TOPRIGHT", -16, -42); f.text:SetJustifyH("LEFT"); f.text:SetWordWrap(true)
	-- (2.3.0-beta1, the plain-words pass, batch 1 #15 and audit #10)
	f.text:SetText(L["This character can disenchant. Want the Disenchant Helper's button on your bags? It lists gear you could disenchant, takes you through it one click at a time, and its estimates get better as you disenchant."])
	f.add = ns.TextButton(f, L["Add Now"], 100, function() DE:OfferAnswer("add") end); f.add:SetHeight(22); f.add:SetPoint("BOTTOMRIGHT", -16, 12)
	f.add.primary = true   -- the one we hope for: drawn in the active (accent) state, in both skins
	-- the quiet choices: plain muted text at the left of the same row, no button chrome
	local function link(text, onClick)
		local b = CreateFrame("Button", nil, f); b:SetHeight(22)
		b.label = b:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall"); b.label:SetPoint("LEFT"); b.label:SetText(text)
		b:SetWidth(b.label:GetStringWidth() + 4)
		b:SetScript("OnClick", onClick)
		b:SetScript("OnEnter", function(self) self.label:SetTextColor(1, 1, 1) end)
		b:SetScript("OnLeave", function(self) local s = ns.Skins:Current(); self.label:SetTextColor(unpack(s.muted)) end)
		b.isLink = true
		return b
	end
	f.later = link(L["Ask Later"], function() DE:OfferAnswer("later") end); f.later:SetPoint("BOTTOMLEFT", 86, 12)
	f.never = link(L["Don't Ask Again"], function() DE:OfferAnswer("never") end); f.never:SetPoint("LEFT", f.later, "RIGHT", 14, 0)
	f.classicSpec = ns.Classic.DialogSpec(f, { hide = { f.closeX }, close = function() DE:OfferAnswer("later") end, restore = function() ns.Skins:ApplyBackdrop(f); local s = ns.Skins:Current(); f:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1) end })
	ns.Skins:Register(f, function(fr)
		ns.Skins:ApplyBackdrop(fr); local s = ns.Skins:Current(); fr:SetBackdropColor(s.bg[1], s.bg[2], s.bg[3], 1)
		fr.title:SetTextColor(unpack(s.heading))
		do local ar, ag, ab = ns.Skins:Accent(); fr.icon:SetVertexColor(ar, ag, ab) end   -- the art, tinted with the accent
		fr.later.label:SetTextColor(unpack(s.muted)); fr.never.label:SetTextColor(unpack(s.muted))
		if fr.add.SetActive then fr.add:SetActive(true) end
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
	end)
	f:Hide()
	ns:CloseOnEscape(f, function() DE:OfferAnswer("later") end)   -- (1.5.4) Escape is Ask Later, as its close is
	ns:CombatWindow(f)   -- (1.5.6) fades in combat like the bags window
	self.offer = f
	return f
end
function DE:Offer()
	if not self:OfferDue() then return false end
	self.offeredThisSession = true
	local f = self:OfferFrame()
	f:ClearAllPoints(); f:SetPoint("CENTER", UIParent, "CENTER", 0, 120)
	f:Show()
	return true
end
function DE:OfferAnswer(what)
	if self.offer then self.offer:Hide() end
	if what == "add" then ns:Set("deEnabled", true); ns:Print(L["The Disenchant Helper is on: its button is beside the Gear Sets shield, and /bs de opens it too."])
	elseif what == "never" then if ns.cdb then ns.cdb.deOfferDeclined = true end end
	self.lastOfferAnswer = what
end
-- (2.0.0-beta18) and the offer comes the next time the bags open, as Settings > Disenchant Helper > Helper Opt-In says,
-- even when Don't Ask Again was chosen this session (that offer had marked the session as offered)
function DE:AskAgain() if ns.cdb then ns.cdb.deOfferDeclined = nil; ns.cdb.deOfferSetup = nil end; self.offeredThisSession = nil end   -- (2.0.0-beta35) and Quick Setup's answer
-- (2.0.0-beta35) Quick Setup or What's New opening by itself: an offer showing is put away unanswered, and comes the next
-- time the bags open. True if one was showing.
function DE:Withdraw()
	local f = self.offer
	if not (f and f:IsShown()) then return false end
	f:Hide()
	self.offeredThisSession = nil
	return true
end
-- Forget what your characters' disenchants taught the helper (1.9.0-beta1: the shared log): the estimates go back to the
-- typical results.
function DE:ResetLearned()
	local sh = shared()
	if sh then sh.results = {}; sh.stats = nil end   -- (1.11.0-beta3) and the Results view's record of them
	if ns.cdb then ns.cdb.deResults = {} end
	if self.frame and self.frame:IsShown() then self:Refresh() end
end
function DE:LearnedCount() local n = 0; for _, e in pairs(self:Log()) do n = n + (type(e) == "table" and (e.n or 0) or 0) end return n end
ns:OnSignal("ADDON_READY", function()
	-- the learned-results schema is checked at login, after the saved data has been validated, so a legacy record is
	-- cleared (and said) at startup rather than on first use
	DE:Log()
	-- the offer, a moment after the bags open (the character's spells are known by then); the windows are
	-- built by a later ADDON_READY handler, so the hook waits a frame for them
	local function hook()
		if ns.Window and ns.Window.main and ns.Window.main.frame and not DE.offerHooked then
			DE.offerHooked = true
			ns.Window.main.frame:HookScript("OnShow", function() local f = C_Timer and C_Timer.After or function(_, fn) fn() end; f(0.2, function() if ns.Window.main.frame:IsShown() then DE:Offer() end end) end)
		end
	end
	if ns.NextFrame then ns:NextFrame("de:offer-hook", hook) else hook() end
end)

-- The keybinding clicks the secure button directly (a CLICK binding); its name for the Keybindings page.
_G["BINDING_NAME_CLICK BagSmithDisenchantButton:LeftButton"] = L["Disenchant Next Item"]
