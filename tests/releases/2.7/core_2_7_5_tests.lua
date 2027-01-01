-- ======== 2.7.5 (Shweep, 1 Jan: "yes build 2.7.5 prod hotfix and add to 2.8") ========
-- Two fixes. The first, from a player's screenshot on 2.7.4: "Error in CHAT_MSG_SYSTEM: Interface/AddOns/BagSmith/Core/MakeRoom.lua:2259:
-- attempt to index local 'msg' (a secret string value, while execution tainted by 'BagSmith')". In dungeons, raids and
-- PvP matches the game hides the text of system chat lines from addons (its API documentation: CHAT_MSG_SYSTEM,
-- SecretInChatMessagingLockdown); type() still says "string", and the Loot Helper read every one of them.
-- Core/Init.lua: ns.Readable. Core/MakeRoom.lua: the CHAT_MSG_SYSTEM listener.
-- The second, Shweep, 1 Jan, before the merge, with two public tables for Forever: "can you look at this page and see how
-- much this would change our base table?", "to confirm you will be updating our foundational table based on the site?",
-- then "I want to make sure we are improving our table for all levels not just what we've already seen". Green items from
-- item level 21, blues up to 25 and epics below 56 were wrong in places. Core/Disenchant.lua: DE.UNCOMMON and its
-- weapons' essence, DE.UNCOMMON_CHANCES, DE.FOREVER_RARE_TO, DE.EPIC_SHARD.
--   1. The first fix: a hidden line is left alone, a readable one still opens the Loot Helper.
--   2. The second: every range's materials and amounts, and what an item is worth with them.
-- The third, Shweep, 1 Jan, of a blue at Vendor 69s 86c with materials of 79s 95c: "curious, why for first item does it
-- suggest to Vendor?", "I feel like it is not obvious", "how would we fit more lang for players?", and of the drawing of
-- it, "let's update 2.7.5". Core/Disenchant.lua: DE:NearMiss, DE:WhyLine, DE:WhyTip, f.cur.why; the margin's help text.
--   3. The third: when it is said, what it says, and that it never disagrees with the recommendation.
--   4. The release: the version, the changelog's section as shipped, the card, and what someone updating finds.
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end

------------------------------------------------------------------------
-- 1. A line the game hides
------------------------------------------------------------------------
package.loaded.mock = nil
local M = require("mock")
M.faithfulEditBox = true
M.sizes[0] = 16
M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
_G.BagSmithCharDB = { version = 1, firstSeen = {} }
_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { makeRoom = true } }, whatsNewSeen = "2.7.4", quickOffered = true }
_G.ERR_QUEST_FAILED_BAG_FULL_S = "%s failed: Inventory is full."
_G.ERR_INV_FULL = "Inventory is full."
local n = M.loadAddon("BagSmith")
M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); for _ = 1, 4 do M.runTimers() end

-- A line the game hides, as the player's client did: a string by its type, and an error for anyone who reads it
local HIDDEN = "Somebody failed: Inventory is full."
local meta = getmetatable("")
local plainIndex, read = meta.__index, 0
local function refuse() read = read + 1; error("attempt to index local 'msg' (a secret string value, while execution tainted by 'BagSmith')", 3) end
meta.__index = function(s, k) if rawequal(s, HIDDEN) then refuse() end return string[k] end
check(type(HIDDEN) == "string" and not pcall(function() return HIDDEN:match("x") end), "(setup) a hidden line says it is a string, and can't be read")

local readable = n.Readable or function() return "no such check" end   -- (2.7.4 and before)
local opened = {}
n.MakeRoom.Show = function(_, mode) opened[#opened + 1] = mode end
local function fresh() n.errorLog, n.MakeRoom.quest, opened, read = nil, nil, {}, 0 end
local function hides(v) return rawequal(v, HIDDEN) end
local function askedHere() return debug.getinfo(3, "S").what == "Lua" end   -- (canaccessvalue answers for its caller)
for _, game in ipairs({
	{ "the game has both questions", secret = hides, can = function(v) return not (hides(v) and askedHere()) end },
	{ "only issecretvalue", secret = hides },
	{ "only canaccessvalue", can = function(v) return not (hides(v) and askedHere()) end },
	{ "the question itself is refused", secret = function(v) if hides(v) then error("secret value refused") end return false end },
}) do
	_G.issecretvalue, _G.canaccessvalue = game.secret, game.can
	fresh()
	check(readable(HIDDEN) == false and readable("plain") == true and readable(nil) == true, game[1] .. ": a hidden value is told from a plain one")
	M.fire("CHAT_MSG_SYSTEM", HIDDEN)
	check(read == 0 and not n.errorLog and #opened == 0, game[1] .. ": a hidden system line is left alone, with no error (" .. tostring((n.errorLog or {})[1]) .. ")")
	M.fire("CHAT_MSG_SYSTEM", "Report to Goldshire failed: Inventory is full.")
	check(not n.errorLog and #opened == 1 and opened[1] == "quest" and n.MakeRoom.quest.title == "Report to Goldshire", game[1] .. ": a line it lets addons read still opens the Loot Helper")
	fresh()
	M.fire("CHAT_MSG_SYSTEM", "Somebody has come online.")
	check(not n.errorLog and #opened == 0, game[1] .. ": any other line opens nothing")
end
-- the red error line isn't hidden: with a quest just refused, it opens the Loot Helper in a dungeon too
_G.issecretvalue, _G.canaccessvalue = hides, nil
fresh()
n.MakeRoom.quest = { kind = "turnin", title = "Report to Goldshire", rewards = {} }
M.fire("CHAT_MSG_SYSTEM", HIDDEN); M.fire("UI_ERROR_MESSAGE", 1, "Inventory is full.")
check(not n.errorLog and #opened == 1 and opened[1] == "quest", "a quest refused where chat is hidden: the red error line still opens it")
-- a client without either question hides nothing
_G.issecretvalue, _G.canaccessvalue = nil, nil
check(readable("plain") == true, "a client with neither question: everything is read, as before")
meta.__index = plainIndex
check((n.errors or 0) == 0, "no errors")

------------------------------------------------------------------------
-- 2. What items disenchant into: every item level from 5 to 65, every kind
------------------------------------------------------------------------
do
	local DE = n.Disenchant
	local A = DE.MATS
	-- written out again here, and not read from the addon: from, to, then { material, chance in percent, min, max } each
	local GREEN_ARMOR = {
		{ 5, 15, { A.strangeDust, 81, 1, 2 }, { A.lesserMagic, 19, 1, 2 } },   -- (his 67 results)
		{ 16, 20, { A.strangeDust, 68, 2, 3 }, { A.greaterMagic, 26, 1, 2 }, { A.smallGlimmering, 6, 1, 1 } },   -- (his 31)
		{ 21, 25, { A.strangeDust, 65, 4, 6 }, { A.lesserAstral, 25, 1, 2 }, { A.smallGlimmering, 10, 1, 1 } },   -- (his 20)
		{ 26, 30, { A.soulDust, 75, 1, 2 }, { A.greaterAstral, 20, 1, 2 }, { A.largeGlimmering, 5, 1, 1 } },
		{ 31, 35, { A.soulDust, 75, 2, 5 }, { A.lesserMystic, 20, 1, 2 }, { A.smallGlowing, 5, 1, 1 } },
		{ 36, 40, { A.visionDust, 75, 1, 2 }, { A.greaterMystic, 20, 1, 2 }, { A.largeGlowing, 5, 1, 1 } },
		{ 41, 45, { A.visionDust, 75, 2, 5 }, { A.lesserNether, 20, 1, 2 }, { A.smallRadiant, 5, 1, 1 } },
		{ 46, 50, { A.dreamDust, 75, 1, 2 }, { A.greaterNether, 20, 1, 2 }, { A.largeRadiant, 5, 1, 1 } },
		{ 51, 55, { A.dreamDust, 75, 2, 5 }, { A.lesserEternal, 22, 1, 2 }, { A.smallBrilliant, 3, 1, 1 } },
		{ 56, 60, { A.illusionDust, 75, 1, 2 }, { A.greaterEternal, 22, 1, 2 }, { A.largeBrilliant, 3, 1, 1 } },
		{ 61, 65, { A.illusionDust, 75, 2, 5 }, { A.greaterEternal, 22, 2, 3 }, { A.largeBrilliant, 3, 1, 1 } },
	}
	local GREEN_WEAPONS = {
		{ 5, 15, { A.strangeDust, 6, 1, 2 }, { A.lesserMagic, 94, 1, 2 } },   -- (his 16)
		{ 16, 20, { A.strangeDust, 20, 2, 3 }, { A.greaterMagic, 75, 1, 2 }, { A.smallGlimmering, 5, 1, 1 } },
		{ 21, 25, { A.strangeDust, 15, 4, 6 }, { A.greaterMagic, 75, 1, 2 }, { A.smallGlimmering, 10, 1, 1 } },
		{ 26, 30, { A.soulDust, 20, 1, 2 }, { A.greaterMagic, 75, 1, 2 }, { A.largeGlimmering, 5, 1, 1 } },
		{ 31, 35, { A.soulDust, 20, 2, 5 }, { A.lesserMystic, 75, 1, 2 }, { A.smallGlowing, 5, 1, 1 } },
		{ 36, 40, { A.visionDust, 20, 1, 2 }, { A.greaterMystic, 75, 1, 2 }, { A.largeGlowing, 5, 1, 1 } },
		{ 41, 45, { A.visionDust, 20, 2, 5 }, { A.lesserNether, 75, 1, 2 }, { A.smallRadiant, 5, 1, 1 } },
		{ 46, 50, { A.dreamDust, 20, 1, 2 }, { A.greaterNether, 75, 1, 2 }, { A.largeRadiant, 5, 1, 1 } },
		{ 51, 55, { A.dreamDust, 22, 2, 5 }, { A.lesserEternal, 75, 1, 2 }, { A.smallBrilliant, 3, 1, 1 } },
		{ 56, 60, { A.illusionDust, 22, 1, 2 }, { A.greaterEternal, 75, 1, 2 }, { A.largeBrilliant, 3, 1, 1 } },
		{ 61, 65, { A.illusionDust, 22, 2, 5 }, { A.greaterEternal, 75, 2, 3 }, { A.largeBrilliant, 3, 1, 1 } },
	}
	local function low(armor)   -- blues to item level 20: the green's, one dust or essence more
		return armor and { 5, 15, { A.strangeDust, 81, 2, 3 }, { A.lesserMagic, 19, 2, 3 } } or { 5, 15, { A.strangeDust, 6, 2, 3 }, { A.lesserMagic, 94, 2, 3 } },
			armor and { 16, 20, { A.strangeDust, 68, 3, 4 }, { A.greaterMagic, 26, 2, 3 }, { A.smallGlimmering, 6, 1, 1 } }
			or { 16, 20, { A.strangeDust, 20, 3, 4 }, { A.greaterMagic, 75, 2, 3 }, { A.smallGlimmering, 5, 1, 1 } }
	end
	local function blue(armor)
		local out = { low(armor) }
		for _, r in ipairs({ { 21, 25, A.smallGlimmering }, { 26, 30, A.largeGlimmering }, { 31, 35, A.smallGlowing }, { 36, 40, A.largeGlowing },
			{ 41, 45, A.smallRadiant }, { 46, 50, A.largeRadiant }, { 51, 55, A.smallBrilliant }, { 56, 65, A.largeBrilliant } }) do out[#out + 1] = { r[1], r[2], { r[3], 100, 1, 1 } } end
		return out
	end
	local EPIC = { { 36, 40, { A.smallRadiant, 100, 2, 4 } }, { 41, 45, { A.smallRadiant, 100, 2, 4 } }, { 46, 50, { A.largeRadiant, 100, 2, 4 } }, { 51, 55, { A.smallBrilliant, 100, 2, 4 } }, { 56, 65, { A.nexusCrystal, 100, 1, 1 } } }
	local KEYS = { [3] = { "3:1", "3:1", "3:1", "3:2", "3:3", "3:4", "3:5", "3:6", "3:7", "3:8" }, [4] = { "4:4", "4:5", "4:6", "4:7", "4:crystal" } }   -- (the results' own ranges, as they were: nobody's recorded results move)
	for _, kind in ipairs({ { "green armor", 2, 4, GREEN_ARMOR }, { "green weapons", 2, 2, GREEN_WEAPONS }, { "blue armor", 3, 4, blue(true) }, { "blue weapons", 3, 2, blue(false) },
		{ "epic armor", 4, 4, EPIC }, { "epic weapons", 4, 2, EPIC } }) do
		local name, q, class, rows = kind[1], kind[2], kind[3], kind[4]
		for i, r in ipairs(rows) do
			local wrong = {}
			for ilvl = r[1], r[2] do
				local list, key = DE:Expectation({ quality = q, ilvl = ilvl, classID = class })
				local good = list ~= nil and #list == #r - 2 and key == (q == 2 and ("2:%d:%s"):format(i, class == 2 and "w" or "a") or KEYS[q][i])
				for j = 3, #r do
					local w, m = r[j], list and list[j - 2]
					if not (m and m[1] == w[1] and math.abs(m[2] * 100 - w[2]) < 0.001 and m[3] == w[3] and m[4] == w[4]) then good = false end
				end
				if not good then wrong[#wrong + 1] = ilvl end
			end
			check(#wrong == 0, ("%s of item level %d to %d: the right materials, chances and amounts (wrong at: %s)"):format(name, r[1], r[2], table.concat(wrong, " ")))
		end
	end
	check(DE:Expectation({ quality = 3, ilvl = 20, classID = 4 }).early and not DE:Expectation({ quality = 3, ilvl = 21, classID = 4 }).early, "a blue's estimate says it is an early one up to item level 20, and not above")
	local lines = DE:LikelyLines({ quality = 2, ilvl = 58, classID = 2 })
	check(lines and #lines == 3 and lines[1]:find(": 1 to 2, about 22%", 1, true) and lines[2]:find(": 1 to 2, about 75%", 1, true) and lines[3]:find(": 1, about 3%", 1, true),
		"the Likely results show it: " .. table.concat(lines or {}, "; "))
	-- what an item is worth: chance, times the average amount, times the price, added up
	local PRICE = { [A.greaterNether] = 18900, [A.lesserNether] = 5999, [A.dreamDust] = 2863, [A.largeRadiant] = 9853,
		[A.greaterEternal] = 36425, [A.illusionDust] = 3867, [A.largeBrilliant] = 21992, [A.greaterMagic] = 900, [A.soulDust] = 700, [A.largeGlimmering] = 1000 }
	local ah = n.AH
	local available, price = ah.Available, ah.Price
	ah.Available = function() return true end
	ah.Price = function(_, what) return PRICE[what.itemID] end
	local function worth(q, ilvl, class) return (DE:MatsValue({ quality = q, ilvl = ilvl, classID = class })) end
	check(worth(2, 48, 2) == math.floor(0.75 * 1.5 * 18900 + 0.20 * 1.5 * 2863 + 0.05 * 9853 + 0.5), "a green weapon of item level 48: with Greater Nether, one or two as one and a half (" .. tostring(worth(2, 48, 2)) .. ")")
	check(worth(2, 48, 4) == math.floor(0.75 * 1.5 * 2863 + 0.20 * 1.5 * 18900 + 0.05 * 9853 + 0.5), "green armor of item level 48 (" .. tostring(worth(2, 48, 4)) .. ")")
	check(worth(2, 63, 2) == math.floor(0.75 * 2.5 * 36425 + 0.22 * 3.5 * 3867 + 0.03 * 21992 + 0.5), "a green weapon of item level 63: two or three Greater Eternal as two and a half (" .. tostring(worth(2, 63, 2)) .. ")")
	check(worth(2, 28, 2) == math.floor(0.75 * 1.5 * 900 + 0.20 * 1.5 * 700 + 0.05 * 1000 + 0.5), "a green weapon of item level 28: with Greater Magic (" .. tostring(worth(2, 28, 2)) .. ")")
	check(worth(4, 48, 4) == 3 * 9853, "an epic of item level 48: two to four shards as three (" .. tostring(worth(4, 48, 4)) .. ")")
	ah.Available, ah.Price = available, price
	-- a material told by the loot chat alone counts for the cast when the range can give it
	local function fits(q, ilvl, class, id)
		local allowed = {}
		for _, m in ipairs(DE:Expectation({ quality = q, ilvl = ilvl, classID = class })) do allowed[m[1]] = true end
		return DE:Attributable({ key = "2:99:w", allowed = allowed }, id)
	end
	check(fits(2, 28, 4, A.greaterAstral) and fits(2, 28, 2, A.greaterMagic) and fits(2, 33, 2, A.lesserMystic) and fits(2, 48, 2, A.greaterNether) and not fits(2, 48, 2, A.lesserNether),
		"the loot chat's word is taken for the range's own essence, and not for the step below's")
	check(fits(3, 18, 2, A.strangeDust) and fits(3, 18, 2, A.greaterMagic) and fits(4, 42, 2, A.smallRadiant), "and for a low blue's dust and essence, and an epic's shards")
	-- a player's own results still decide from 20 disenchants in a range
	DE:Log()["2:8:w"] = { n = 20, mats = { [A.dreamDust] = 40 }, seen = { [A.dreamDust] = 20 } }
	local own, basis = DE:Expected({ quality = 2, ilvl = 48, classID = 2 })
	check(basis == "yours" and #own == 1 and own[1][1] == A.dreamDust and own[1][2] == 2, "a player's own 20 results still take over in their range")
	DE:Log()["2:8:w"] = nil
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Why it suggests selling, when disenchanting would pay a little more
------------------------------------------------------------------------
do
	local BLUE = { id = 7201, name = "Curio Necklace", q = 3, count = 1, class = 4, subclass = 0, price = 6986, ilvl = 28, equip = "INVTYPE_NECK" }
	local CHEAP = { id = 7202, name = "Silk Boots", q = 3, count = 1, class = 4, subclass = 1, price = 9000, ilvl = 28, equip = "INVTYPE_FEET" }
	package.loaded.mock = nil
	M = require("mock")
	M.put(0, 1, BLUE); M.put(0, 2, CHEAP)
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", deEnabled = true, deLeveling = "never" } }, whatsNewSeen = "9.9.9", quickOffered = true }
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 150 end
	_G.GetSpellInfo = function(id) if id == 13262 then return "Disenchant" end end
	_G.RegisterStateDriver, _G.UnregisterStateDriver = function() end, function() end
	local shard = 7995
	_G.Auctionator = { API = { v1 = {
		GetAuctionPriceByItemLink = function(_, link) local id = tonumber(link:match("item:(%d+)")); if id ~= 7201 and id ~= 7202 then return shard end end,
		GetAuctionPriceByItemID = function(_, id) if id ~= 7201 and id ~= 7202 then return shard end end,
		GetAuctionAgeByItemLink = function() return nil end,
	} } }
	GameTooltip.ClearLines = GameTooltip.ClearLines or function(self) self.lines = {} end
	n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local DE = n.Disenchant
	DE:Show(); M.runTimers(); M.runTimers()
	local f = DE.frame
	local byID = {}
	for _, r in ipairs(f.rows or {}) do if r:IsShown() and r.entry then byID[r.entry.itemID] = r end end
	local blue, cheap = byID[7201] and byID[7201].entry, byID[7202] and byID[7202].entry
	check(blue and cheap and blue.vendor == 6986 and blue.mats == 7995 and blue.verdict == "vendor" and cheap.verdict == "vendor", "(setup) his item, 69s 86c at the vendor and 79s 95c of materials, and one the vendor pays more for")
	local money, line = DE.Money, "Disenchanting pays 9% more. You ask for 10%."
	local function tip() return table.concat(GameTooltip.lines or {}, "\n") end
	-- the item's panel: one line under the recommendation, in the muted color, only for the near miss
	DE:Select(blue); M.runTimers()
	check(f.cur.verdict.text:find("^Vendor") and f.cur.why.text == line, "his item: Vendor, and under it " .. tostring(f.cur.why.text))
	local p = f.cur.why.points and f.cur.why.points[1] or {}
	check(p[1] == "TOPLEFT" and p[2] == f.cur.verdict and p[3] == "BOTTOMLEFT", "right under the recommendation")
	check(f.cur.why.width == f.cur.verdict.width and (f.cur.why.width or 0) > 200, "as wide as the lines above it: it stays left of the likely results")
	check(f.cur.name.text == "Curio Necklace" and f.cur.values.text:find(money(7995), 1, true) ~= nil and byID[7201].cells[6].text == "Vendor", "the values and the list's one word, as before")
	-- the tooltip: the two prices compared, and the same words; on the row and on the panel
	local want = "Why Vendor:\nVendor " .. money(6986) .. "\nIts materials, after the auction house's 5% cut " .. money(7595) .. "\n" .. line
	byID[7201]:GetScript("OnEnter")(byID[7201])
	local row = tip()
	check(GameTooltip.shown and row:find(want, 1, true) ~= nil, "its tooltip: what the vendor pays, what the materials bring after the cut, how much more that is (" .. row .. ")")
	local a, b = row:find("Why Vendor:", 1, true), row:find("Likely results", 1, true)
	check(a and b and a < b, "before the likely results")
	GameTooltip:Hide(); f.cur.hover:GetScript("OnEnter")(f.cur.hover)
	check(tip() == row, "the same on the item's own lines at the top")
	GameTooltip:Hide()
	local bottom
	for _, pt in ipairs(f.cur.hover.points or {}) do if pt[1] == "BOTTOMLEFT" then bottom = pt end end
	check(bottom and bottom[2] == f.cur.icon and bottom[5] == -14, "pointing at the new line shows it too, and the area ends above the buttons")
	DE:Select(cheap); M.runTimers()
	check(f.cur.why.text == "", "an item the vendor pays more for: nothing under its recommendation")
	byID[7202]:GetScript("OnEnter")(byID[7202])
	check(not tip():find("Why ", 1, true), "nor in its tooltip")
	GameTooltip:Hide()
	-- a recommendation that took two lines leaves no room: the tooltip still has it
	f.cur.verdict.GetNumLines = function() return 2 end
	DE:Select(blue); M.runTimers()
	check(f.cur.why.text == "", "a recommendation over two lines: not on top of the buttons")
	f.cur.verdict.GetNumLines = function() return 1 end
	DE:Select(cheap); DE:Select(blue); M.runTimers()
	check(f.cur.why.text == line, "over one line: there again")
	-- the margin lowered to what it is over by: Disenchant, and nothing to explain
	n.db.deMargin = 0.05; DE:Refresh(); M.runTimers()
	check(DE:Verdict(blue) == "de" and (f.cur.why.text == "" or DE.current ~= blue), "at 5% it suggests Disenchant, with no such line")
	n.db.deMargin = 0.10; DE:Refresh(); M.runTimers()

	-- every mix of prices and margins: said exactly when disenchanting pays more than the best sale and isn't suggested
	local wrong, said, seen = {}, 0, {}
	for _, margin in ipairs({ 0, 0.01, 0.05, 0.10, 0.25, 1 }) do for _, ahMargin in ipairs({ 0, 0.05, 0.20, 0.50 }) do
		n.db.deMargin, n.db.deAhMargin = margin, ahMargin
		for _, vendor in ipairs({ 0, 1, 100, 6986, 10000 }) do for _, ah in ipairs({ 0, 1, 7000, 10600, 12100, 20000 }) do for _, mats in ipairs({ 0, 1, 106, 7400, 7995, 8088, 8089, 10527, 12600, 30000 }) do for _, bound in ipairs({ true, false }) do
			local e = { vendor = vendor, ah = ah > 0 and ah or nil, mats = mats, bound = bound }
			e.verdict = DE:Verdict(e)
			local m = DE:NearMiss(e)
			local sale, net = math.max(vendor, bound and 0 or ah * 0.95), mats * 0.95
			local should = e.verdict ~= "de" and sale > 0 and net > sale + 1e-6
			if (m ~= nil) ~= should then wrong[#wrong + 1] = ("%s/%s/%s %s"):format(vendor, ah, mats, e.verdict) end
			if m then
				said = said + 1; seen[e.verdict .. (m.overAH and "+ah" or "")] = true
				local pct = tonumber(m.more:match("^(%d+)%%$")) or 0
				if pct >= m.margin or (pct == 0) ~= (m.more == "less than 1%") or math.abs(pct - (net / sale - 1) * 100) > 1.01 then wrong[#wrong + 1] = "more " .. m.more .. " of " .. m.margin end
				if m.overAH ~= (e.verdict == "vendor" and not bound and ah * 0.95 > vendor) then wrong[#wrong + 1] = "overAH" end
				if (m.ah > 0) ~= (not bound and math.floor(ah * 0.95 + 0.5) > 0) then wrong[#wrong + 1] = "AH price" end
			elseif DE:WhyLine(e) ~= "" then wrong[#wrong + 1] = "a line for nothing" end
		end end end end
	end end
	check(#wrong == 0 and said > 200 and seen.vendor and seen.ah and seen["vendor+ah"], ("the reason and the recommendation agree in every mix (%d said, %d wrong: %s)"):format(said, #wrong, tostring(wrong[1])))
	n.db.deMargin, n.db.deAhMargin = 0.10, 0.20
	-- just under the margin never rounds up to it
	local e = { vendor = 10000, mats = 11570, bound = true }; e.verdict = DE:Verdict(e)
	check(e.verdict == "vendor" and DE:WhyLine(e) == line, "9.9% more reads 9%, never 10% of 10%: " .. DE:WhyLine(e))
	e = { vendor = 10000, mats = 10530, bound = true }; e.verdict = DE:Verdict(e)
	check(DE:WhyLine(e) == "Disenchanting pays less than 1% more. You ask for 10%.", "a hair more: " .. DE:WhyLine(e))
	-- the best sale is the AH's: against the AH it is, and why the vendor and not the AH
	local function whyTip(x) GameTooltip.lines = {}; DE:WhyTip(GameTooltip, x); return tip() end
	e = { vendor = 10000, ah = 15000, mats = 15600 }; e.verdict = DE:Verdict(e)
	check(e.verdict == "ah" and DE:WhyLine(e) == "Disenchanting pays 4% more. You ask for 10%.", "Sell at AH, with the materials a little over it: " .. DE:WhyLine(e))
	check(whyTip(e) == "Why Sell at AH:\nVendor " .. money(10000) .. "\nThe item, after the auction house's 5% cut " .. money(14250) .. "\nIts materials, after the auction house's 5% cut " .. money(14820) .. "\nDisenchanting pays 4% more. You ask for 10%.\n ", "its three prices: " .. tip())
	e = { vendor = 10000, ah = 12100, mats = 12600 }; e.verdict = DE:Verdict(e)
	check(e.verdict == "vendor" and DE:WhyLine(e) == "Disenchanting beats the AH by 4%. You ask for 10%.", "Vendor, with the AH and the materials both over it: " .. DE:WhyLine(e))
	check(whyTip(e):find("\nDisenchanting beats the AH by 4%. You ask for 10%.\nThe AH beats the vendor by 15%. You ask for 20%.\n", 1, true) ~= nil, "both reasons: " .. tip())
	e.vendor = 0; e.ah, e.mats, e.verdict = 12100, 12600, DE:Verdict({ vendor = 0, ah = 12100, mats = 12600 })
	check(not whyTip(e):find("Vendor ", 1, true), "nothing a vendor pays: no vendor price")
	-- where there is nothing to say: held back, no price, no auction addon, while leveling
	e = { vendor = 6986, mats = 7995, bound = true, verdict = "vendor" }
	check(DE:NearMiss(e) ~= nil and DE:NearMiss({ vendor = 6986, mats = 7995, bound = true, verdict = "vendor", held = "itemtree" }) == nil, "a held-back item says why it is held back instead")
	check(DE:NearMiss({ vendor = 6986, verdict = "unknown" }) == nil and DE:NearMiss(nil) == nil, "no materials' price, or no item: nothing")
	n.db.deLeveling = "always"
	check(DE:Verdict(e) == "de" and DE:NearMiss(e) == nil, "while leveling it suggests Disenchant there")
	n.db.deLeveling = "never"
	local avail = n.AH.Available
	n.AH.Available = function() return false end
	check(DE:NearMiss(e) == nil and DE:WhyLine(e) == "", "without an auction addon: nothing")
	n.AH.Available = avail
	check((n.errors or 0) == 0, "no errors")
	DE:Close(); M.runTimers()
end

------------------------------------------------------------------------
-- 4. The release
------------------------------------------------------------------------
local ver = slurp("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.5" or ver:find("^2%.7%.[6-9]%d*$") or ver:find("^2%.7%.[6-9]%d*%-beta%d+$") or ver:find("^2%.7%.%d%d+") or ver:find("^2%.[8-9]") or ver:find("^2%.%d%d") or ver:find("^[3-9]%."),
	"the TOC's version is 2.7.5, not a beta (or a later release, or a later patch's beta): " .. ver)
local top = ("\n" .. slurp("BagSmith/CHANGELOG.md")):match("\n## 2%.7%.5\n(.-)\n## 2%.7%.4\n")
check(top ~= nil, "one 2.7.5 section, right above 2.7.4")
top = "\n" .. (top or "")
check(top:gsub("\n  ", " "):gsub("%s+$", "") == "\n\nChanged:\n"
	.. "- The Disenchant Helper now says why it suggests selling an item that would pay more disenchanted, when the difference is less than 'Disenchant Must Beat Selling By' asks for. "
	.. "The difference is under its suggestion, and the item's tooltip has the prices behind it. "
	.. "The auction house's 5% cut is taken off the materials first, as before, and that setting's help text now says so.\n"
	.. "- What's New has a card for this update, on its own button under the 2.7 tab.\n\nFixed:\n"
	.. "- The Disenchant Helper's table of what items disenchant into was wrong in places, so the value it showed could be too high or too low. "
	.. "Every item level has been checked and corrected: green items from item level 21, blue items up to item level 25, and epics below item level 56. "
	.. "Its advice may change for items you already have, most of all for green weapons. Your own results still take over after 20 disenchants in a range.\n"
	.. "- In dungeons, raids and PvP matches, BagSmith could show \"Error in CHAT_MSG_SYSTEM\" in chat. "
	.. "The game hides some chat messages from addons there, and the Loot Helper tried to read one. It was harmless, and it no longer happens.", "two changed, two fixed, word for word")
local long, dash = false, false
for line in (top .. "\n"):gmatch("(.-)\n") do
	if #line > 116 then long = true end
	if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
end
check(not long and not dash, "no line over 116 characters, no em or en dashes")
-- The card, as shipped, and what someone updating from 2.7.4 finds
do
	package.loaded.mock = nil
	M = require("mock")
	for b, size in pairs({ [0] = 16, [1] = 6 }) do M.sizes[b] = size end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "icons", grp = "type" } }, whatsNewSeen = "2.7.4", whatsNewButtonSeen = "2.7.4",
		whatsNewPatchSeen = { ["2.7.4"] = true, ["2.7.3"] = true, ["2.7.2"] = true } }
	_G.BagSmithWhatsNew = nil
	n = M.loadAddon("BagSmith")
	n.version = "2.7.5"   -- (the mock has no TOC: the release this card is for)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers()
	local WN = n.WhatsNew
	local card = { items = {} }
	for _, x in ipairs(WN.ENTRIES) do if x.v == "2.7.5" then card = x end end
	check(card.heading == "BagSmith 2.7.5" and #card.items == 3 and card.opens == nil and card.note == nil and card.art == nil, "the 2.7.5 card: three items, no note, no picture, and it does not open by itself")
	check(card.items[1] == "|cfffac775Better Disenchant Values:|r some of what the Disenchant Helper expected from your items was wrong, so the value it showed could be too high or too low. Every item level has been checked and corrected, so its advice may change for items you already have, most of all for green weapons. Your own results still take over after 20 disenchants in a range."
		and card.items[2] == "|cfffac775Why It Suggests Selling:|r when disenchanting would pay more, but by less than you ask for in Settings, the Disenchant Helper now says so under its suggestion. Hover the item to see the prices behind it."
		and card.items[3] == "|cfffac775No More Error in Dungeons:|r in dungeons, raids and PvP matches, BagSmith could show an error in chat. It was harmless, and it no longer happens.", "its items, as shipped")
	local tabs = WN:Tabs()
	local at
	for _, tab in ipairs(tabs) do
		if tab.primary.v == "2.7.0" then
			for i, p in ipairs(tab.patches) do if p == card then at = i end end
			check(at and tab.patches[at + 1] and tab.patches[at + 1].v == "2.7.4" and tab.patches[at + 2].v == "2.7.3", "its own button under the 2.7 tab, before 2.7.4's and 2.7.3's")
		end
	end
	check(not WN:Pending() and WN:UnseenOpener() == nil, "someone updating from 2.7.4 is shown no card by itself")
	ToggleAllBags(); M.runTimers(); M.runTimers()
	check(not (BagSmithWhatsNew and BagSmithWhatsNew:IsShown()), "the bags open: no card")
	check(WN:PatchNew(card) == true and WN:ButtonNew() == true, "NEW on its button and on Settings' What's New button, until it is opened")
	WN:ShowLatest(); M.runTimers(); WN:SelectPatch(at or 1); M.runTimers()
	local f = BagSmithWhatsNew
	check(f and f:IsShown() and WN:PatchNew(card) == false, "opened: its notes show, and its NEW is cleared")
	WN:Close(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end
