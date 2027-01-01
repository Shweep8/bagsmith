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
--   3. The release: the version, the changelog's section as shipped, the card, and what someone updating finds.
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
-- 3. The release
------------------------------------------------------------------------
local ver = slurp("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n]+)\n") or ""
check(ver == "2.7.5" or ver:find("^2%.7%.[6-9]%d*$") or ver:find("^2%.7%.[6-9]%d*%-beta%d+$") or ver:find("^2%.7%.%d%d+") or ver:find("^2%.[8-9]") or ver:find("^2%.%d%d") or ver:find("^[3-9]%."),
	"the TOC's version is 2.7.5, not a beta (or a later release, or a later patch's beta): " .. ver)
local top = ("\n" .. slurp("BagSmith/CHANGELOG.md")):match("\n## 2%.7%.5\n(.-)\n## 2%.7%.4\n")
check(top ~= nil, "one 2.7.5 section, right above 2.7.4")
top = "\n" .. (top or "")
check(top:gsub("\n  ", " "):gsub("%s+$", "") == "\n\nChanged:\n- What's New has a card for this update, on its own button under the 2.7 tab.\n\nFixed:\n"
	.. "- The Disenchant Helper's table of what items disenchant into was wrong in places, so the value it showed could be too high or too low. "
	.. "Every item level has been checked and corrected: green items from item level 21, blue items up to item level 25, and epics below item level 56. "
	.. "Its advice may change for items you already have, most of all for green weapons. Your own results still take over after 20 disenchants in a range.\n"
	.. "- In dungeons, raids and PvP matches, BagSmith could show \"Error in CHAT_MSG_SYSTEM\" in chat. "
	.. "The game hides some chat messages from addons there, and the Loot Helper tried to read one. It was harmless, and it no longer happens.", "one changed, two fixed, word for word")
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
	check(card.heading == "BagSmith 2.7.5" and #card.items == 2 and card.opens == nil and card.note == nil and card.art == nil, "the 2.7.5 card: two items, no note, no picture, and it does not open by itself")
	check(card.items[1] == "|cfffac775Better Disenchant Values:|r some of what the Disenchant Helper expected from your items was wrong, so the value it showed could be too high or too low. Every item level has been checked and corrected, so its advice may change for items you already have, most of all for green weapons. Your own results still take over after 20 disenchants in a range."
		and card.items[2] == "|cfffac775No More Error in Dungeons:|r in dungeons, raids and PvP matches, BagSmith could show an error in chat. It was harmless, and it no longer happens.", "its items, as shipped")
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
