--[[
	BagSmith - Core/Classify.lua
	Item categories, bind text, search syntax and filter predicates.
--]]

local ADDON, ns = ...
local L = ns.L

-- Item IDs that are currencies-in-disguise (battleground marks, raid tokens, tickets).
-- Filled in from beta dumps; anything here lands in the Tokens category and the currency drawer.
-- Items that act as currencies but are ordinary items (marks, coins, tickets).
-- By item ID so it works in every client language; /bs dump prints IDs so
-- the list can grow. Starting set: classic-era PvP marks, event tickets,
-- Argent Dawn tokens and scourgestones, Zul'Gurub coins and bijous, AQ scarabs.
ns.TOKEN_IDS = {}
for _, id in ipairs({
	20558, 20559, 20560,                                   -- Warsong Gulch, Arathi Basin, Alterac Valley marks
	19182,                                                 -- Darkmoon Faire Prize Ticket
	12844, 12840, 12841, 12843,                            -- Argent Dawn Valor Token, scourgestones
	19698, 19699, 19700, 19701, 19702, 19703, 19704, 19705, 19706,   -- Zul'Gurub coins
	19707, 19708, 19709, 19710, 19711, 19712, 19713, 19714, 19715,   -- Zul'Gurub bijous
	20858, 20859, 20860, 20861, 20862, 20863, 20864, 20865,           -- Ahn'Qiraj scarabs
}) do ns.TOKEN_IDS[id] = true end

-- Blizzard's named item classes, with the classic numbers as fallback.
local IC = Enum and Enum.ItemClass or {}
local CLASS = {
	Consumable = IC.Consumable or 0, Container = IC.Container or 1, Weapon = IC.Weapon or 2,
	Gem = IC.Gem or 3, Armor = IC.Armor or 4, Reagent = IC.Reagent or 5, Projectile = IC.Projectile or 6,
	Tradegoods = IC.Tradegoods or 7, Recipe = IC.Recipe or 9, CurrencyTokenObsolete = IC.CurrencyTokenObsolete or 10,
	Quiver = IC.Quiver or 11, Questitem = IC.Questitem or 12, Key = IC.Key or 13, Miscellaneous = IC.Miscellaneous or 15,
}
local MISC = Enum and Enum.ItemMiscellaneousSubclass or {}
local MISC_REAGENT = MISC.Reagent or 1
ns.ITEM_CLASS = CLASS

-- (1.5.0-beta9) What kind of consumable an item is, by the game's own consumable types (the same numbers on Classic
-- and Retail): 1 Potion, 2 Elixir, 3 Flask, 4 Scroll, 5 Food & Drink, 6 Item Enhancement, 7 Bandage; anything else
-- (0 Generic, 8 Other, and Retail's newer kinds) is Other. Food & Drink is split by the item's use spell, compared
-- with the game's own names for eating and drinking in the player's language: drinking is Drink; eating, both, or
-- anything else is Food. nil while the game hasn't loaded the item's use spell yet (it stays in Consumables until then).
local CONS_SUB = { [1] = "Potion", [2] = "Elixir", [3] = "Flask", [4] = "Scroll", [5] = "FoodDrink", [6] = "Enhance", [7] = "Bandage" }
ns.FOOD_SPELL_ID, ns.DRINK_SPELL_ID = 433, 430
-- (1.5.0-beta10) Alcohol goes to Other Consumables, so Drink stays mana drinks (Shweep's call). Recognised by the use
-- spell's ID in any language (11007 Weak Alcohol, confirmed on WoW Forever); other strengths by the English word
-- "Alcohol" in the spell name until their IDs are confirmed with /bs consumables.
ns.ALCOHOL_SPELL_IDS = { [11007] = true }
local function spellName(id)
	local n = GetSpellInfo and GetSpellInfo(id)
	if not n and C_Spell and C_Spell.GetSpellName then n = C_Spell.GetSpellName(id) end
	return n
end
function ns:ItemUseSpell(itemID)
	local get = (C_Item and C_Item.GetItemSpell) or GetItemSpell
	if not (get and itemID) then return nil end
	return get(itemID)
end
-- (2.2.0-beta3) A Food & Drink item the game names no use spell for: its data is asked for once a session, and once
-- the game has answered (its own GET_ITEM_INFO_RECEIVED, or USE_SETTLE seconds gone if the game sends none for data it
-- already had) and there is still no use spell, the item has none and is settled with Other. (Before, it was
-- "waiting" for ever: its data asked for on every scan, and, while it waited, every other item's data arriving rescanned
-- the bags. On WoW Forever the game sends nothing when asked for data it already has, so the settling is by USE_SETTLE
-- at the next scan.)
local useAsked, useAnswered = {}, {}
ns.USE_SETTLE = 5
ns:OnSignal("ADDON_READY", function()
	ns:On("GET_ITEM_INFO_RECEIVED", function(itemID) itemID = tonumber(itemID); if itemID and useAsked[itemID] then useAnswered[itemID] = true end end)
end)
local function itemLoaded(id)
	if C_Item and C_Item.IsItemDataCachedByID then
		local ok, cached = pcall(C_Item.IsItemDataCachedByID, id)
		if ok and cached ~= nil then return cached and true or false end
	end
	local info = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	return info ~= nil and info(id) ~= nil
end
function ns:ConsumableKind(rec)
	if not rec or rec.classID ~= CLASS.Consumable then return nil end
	local kind = CONS_SUB[rec.subclassID] or "Other"
	if kind ~= "FoodDrink" then return kind end
	local name, spellID = ns:ItemUseSpell(rec.itemID)
	if not name then
		local id = tonumber(rec.itemID)
		if not id then return nil end
		-- (2.2.0-beta3) asked, answered, still none: settled
		if useAsked[id] and itemLoaded(id) and (useAnswered[id] or (GetTime and GetTime() - useAsked[id] >= ns.USE_SETTLE)) then return "Other" end
		if not useAsked[id] then
			useAsked[id] = GetTime and GetTime() or 0
			if C_Item and C_Item.RequestLoadItemDataByID then C_Item.RequestLoadItemDataByID(id) end
		end
		return nil
	end
	if (spellID and ns.ALCOHOL_SPELL_IDS[spellID]) or name:find("Alcohol", 1, true) then return "Other" end
	if name == (spellName(ns.DRINK_SPELL_ID) or "Drink") then return "Drink" end
	return "Food"   -- eating, both (a mana cake's combined spell), or anything else in Food & Drink
end
-- The section a consumable splits into, when Split Consumables is on for its kind; and whether the answer has to wait
-- for the item's use spell (then nothing is cached).
local consGen = 0
function ns:ConsSplitChanged() consGen = consGen + 1 end
local function consSection(rec)
	local db = ns.db
	if not (db and db.splitCons) then return nil, false end
	local kind = ns:ConsumableKind(rec)
	if not kind then ns:WaitForItem(rec.itemID); return nil, true end   -- (a rescan follows when the game sends the item's details)
	if (db.splitConsTypes or {})[kind] == false then return nil, false end
	return ns.CONS_ID[kind], false
end

-- (1.7.0-beta6) The section a piece of gear splits into, when Split Gear by Binding is on for its binding.
local function gearSection(rec)
	local db = ns.db
	if not (db and db.splitGear) then return nil end
	local kind
	if rec.isBound or rec.bindType == 1 then kind = "Soulbound" elseif rec.bindType == 2 then kind = "BoE" end
	if not kind or (db.splitGearTypes or {})[kind] == false then return nil end
	return ns.GEAR_ID[kind]
end

-- Category results are cached per item and every detail the answer uses
-- (quality, quest flag, class, subclass, binding, crafting reagent).
local catCache, catCount = {}, 0
-- (2.4.1, Shweep: "shadowforge key is showing under quests - not the keyring section") A key: anything on the keyring
-- (only keys go there, whatever else the game says of them), or an item of the game's Key class anywhere. Its section
-- is Keys, before every other answer: the game also calls some keys quest items (the Shadowforge Key), and the quest
-- check used to come first.
function ns:IsKey(rec)
	if not rec or rec.empty then return false end
	-- a grey one stays junk, as before (Sell All Junk sells greys: one shown in Keys would be sold from there)
	if rec.quality == 0 then return false end
	if ns.KEYRING and rec.bag == ns.KEYRING then return true end
	return rec.classID ~= nil and rec.classID == CLASS.Key
end
-- (2.5.0-beta22, BearAE on Discord: "library collection books are "Reagents"", and Shweep: a built-in "Library Books"
-- section, "yes, and yes 2.5") Forever's library collection books (Mummies: A Guide to the Unsavory Undead, Everyday
-- Etiquette, Nar'thalas Almanac, Vol. 74...) are Miscellaneous: Reagent to the game, with no use spell to tell them by.
-- Their tooltip does: each description ends "A fine addition to any library's collection." (Shweep's tooltips of
-- three, one with two spaces before it; spaces are run together when read). Read only for an item that would be in
-- Reagents. English only: in another language they stay in Reagents.
ns.LIBRARY_WORDS = "a fine addition to any library"
-- (2.6.0-beta1, Shweep: "treat IDs as primary w/ our current solution as a back for any future books") The 40 library
-- collection books by item ID, so they're found in every language and whatever their tooltip says; the words above
-- stay the fallback for a book added later. The IDs: Librarian's book list (MIT, thoriphes), from foreverchanges.pro,
-- Wowhead Forever and zockify.com (CREDITS.txt).
ns.LIBRARY_BOOK_IDS = {
	[203755] = true,   -- Archmage Theocritus' Research Journal
	[203754] = true,   -- Archmage Antonidas: The Unabridged Autobiography
	[209845] = true,   -- Bewitchments and Glamours
	[208860] = true,   -- Rumi of Gnomeregan: The Collected Works
	[209849] = true,   -- Crimes Against Anatomy
	[209850] = true,   -- Runes of the Sorcerer-Kings
	[209848] = true,   -- Goaz Scrolls
	[209844] = true,   -- The Dalaran Digest, Vol. 23
	[210177] = true,   -- Ataeric: On Arcane Curiosities
	[208185] = true,   -- The Apothecary's Metaphysical Primer
	[209843] = true,   -- Nar'thalas Almanac, Vol. 74
	[209847] = true,   -- Arcanic Systems Manual
	[208800] = true,   -- Baxtan: On Destructive Magics
	[209846] = true,   -- Secrets of the Dreamers
	[209851] = true,   -- Fury of the Land
	[207972] = true,   -- The Lessons of Ta'zo
	[213165] = true,   -- Basilisks: Should Petrification be Feared?
	[215683] = true,   -- Geomancy: The Stone-Cold Truth
	[215815] = true,   -- Defensive Magics 101
	[215822] = true,   -- RwlRwlRwlRwl!
	[215816] = true,   -- A Web of Lies: Debunking Myths and Legends
	[215817] = true,   -- Demons and You
	[215820] = true,   -- Mummies: A Guide to the Unsavory Undead
	[220345] = true,   -- Sanguine Sorcery
	[220346] = true,   -- Legends of the Tidesages
	[220349] = true,   -- Stonewrought Design
	[228134] = true,   -- Northern Kalimdor - A Comprehensive Guide
	[228141] = true,   -- Necromancy 101
	[228135] = true,   -- A Study of the Light
	[228138] = true,   -- The Knight and the Lady
	[228136] = true,   -- Ka-Boom!
	[215824] = true,   -- A Luddite's Guide to Caring for Your Demonic Pet
	[220347] = true,   -- The Liminal and the Arcane
	[220348] = true,   -- Everyday Etiquette
	[220350] = true,   -- Venomous Journeys
	[220352] = true,   -- A Mind of Metal
	[220353] = true,   -- Conjurer's Codex
	[228132] = true,   -- Undead Potatoes
	[228140] = true,   -- Scourge: Undead Menace or Misunderstood?
	[228133] = true,   -- Magma or Lava?
}
-- true, false, or nil while the item's tooltip isn't known (then the scanner is asked to look again when it is)
function ns:IsLibraryBook(rec)
	if type(rec) ~= "table" then return false end
	if rec.itemID and ns.LIBRARY_BOOK_IDS[tonumber(rec.itemID)] then return true end   -- (2.6.0-beta1) by ID first
	local U = ns.Usability
	if not (U and U.TooltipHas) then return false end
	local has = U:TooltipHas(rec, ns.LIBRARY_WORDS)
	if has == nil and U:TextPending(rec) then ns:WaitForItem(rec.itemID) end   -- (a rescan when its data arrives; only that item's)
	return has
end
function ns:Categorize(rec)
	if ns:IsKey(rec) then return "Keys" end
	if rec.quality == 0 then return "Junk" end
	local class, sub = rec.classID, rec.subclassID
	-- The key holds everything the answer uses, so an item first seen before
	-- the game supplied all its details gets a fresh answer once it has them.
	local key = rec.itemID and (rec.itemID .. ":" .. tostring(rec.quality) .. ":" .. (rec.isQuest and 1 or 0) .. ":" .. tostring(rec.classID)
		.. ":" .. tostring(rec.subclassID) .. ":" .. tostring(rec.bindType) .. ":" .. (rec.isCraftingReagent and 1 or 0) .. ":" .. consGen
		.. ":" .. (rec.isBound and 1 or 0)) or nil   -- (1.7.0-beta6) bound or not: a BoE you equip moves to Gear: Soulbound
	if key and catCache[key] then return catCache[key] end
	local cat
	if rec.itemID and ns.TOKEN_IDS[rec.itemID] then cat = "Tokens"
	elseif rec.itemID and ns.LIBRARY_BOOK_IDS[rec.itemID] then cat = "LibraryBooks"   -- (2.6.0-beta1) a known book, whatever the game types it
	elseif rec.isQuest or class == CLASS.Questitem or rec.bindType == 4 then cat = "Quest"
	elseif class == CLASS.Key then cat = "Keys"
	elseif class == CLASS.Weapon or class == CLASS.Armor then cat = gearSection(rec) or "Gear"
	elseif class == CLASS.Consumable or class == CLASS.Projectile then
		cat = "Consumables"
		if class == CLASS.Consumable then
			local split, waiting = consSection(rec)
			if split then cat = split end
			if waiting then key = nil end   -- ask again once the game has the item's use spell
		end
	elseif class == CLASS.Tradegoods or class == CLASS.Gem then cat = "TradeGoods"
	elseif class == CLASS.Recipe then cat = "Recipes"
	elseif class == CLASS.CurrencyTokenObsolete then cat = "Tokens"
	elseif class == CLASS.Reagent or (class == CLASS.Miscellaneous and sub == MISC_REAGENT) then
		-- (2.5.0-beta22) a library collection book is a reagent to the game: Library Books, once its tooltip says so
		local book = ns:IsLibraryBook(rec)
		cat = book and "LibraryBooks" or "Reagents"
		if book == nil then key = nil end   -- (its tooltip not known yet: asked again on the rescan its data brings)
	elseif class == CLASS.Miscellaneous then
		if rec.isCraftingReagent then cat = "TradeGoods"
		else cat = "Other" end
	elseif rec.isCraftingReagent then cat = "TradeGoods"
	else cat = "Other" end
	if key and class ~= nil then
		if catCount > 2000 then catCache, catCount = {}, 0 end
		catCache[key] = cat; catCount = catCount + 1
	end
	return cat
end

function ns:BindText(rec)
	if rec.isBound then return "BoP" end
	local b = rec.bindType
	if b == 2 then return "BoE" elseif b == 1 then return "BoP" elseif b == 3 then return "BoU" end
	return ""
end

-- (2.8.0-beta1) the Bind column's word (ns:BindText is compared and saved, so it stays as it is)
local BIND_LABEL = { BoE = L["BoE"], BoP = L["BoP"], BoU = L["BoU"] }
function ns:BindLabel(rec) return BIND_LABEL[ns:BindText(rec)] or "" end

local SLOT_NAME = {
	INVTYPE_HEAD = L["Head"], INVTYPE_NECK = L["Neck"], INVTYPE_SHOULDER = L["Shoulder"], INVTYPE_BODY = L["Shirt"], INVTYPE_CHEST = L["Chest"],
	INVTYPE_ROBE = L["Chest"], INVTYPE_WAIST = L["Waist"], INVTYPE_LEGS = L["Legs"], INVTYPE_FEET = L["Feet"], INVTYPE_WRIST = L["Wrist"],
	INVTYPE_HAND = L["Hands"], INVTYPE_FINGER = L["Finger"], INVTYPE_TRINKET = L["Trinket"], INVTYPE_CLOAK = L["Back@slot"], INVTYPE_WEAPON = L["One-Hand"],
	INVTYPE_SHIELD = L["Off Hand"], INVTYPE_2HWEAPON = L["Two-Hand"], INVTYPE_WEAPONMAINHAND = L["Main Hand"], INVTYPE_WEAPONOFFHAND = L["Off Hand"],
	INVTYPE_HOLDABLE = L["Held"], INVTYPE_RANGED = L["Ranged"], INVTYPE_RANGEDRIGHT = L["Ranged"], INVTYPE_THROWN = L["Thrown"],
	INVTYPE_RELIC = L["Relic"], INVTYPE_TABARD = L["Tabard"], INVTYPE_BAG = L["Bag"], INVTYPE_QUIVER = L["Quiver"], INVTYPE_AMMO = L["Ammo"],
}
function ns:SlotText(rec)
	return SLOT_NAME[rec.equipLoc or ""] or ""
end

-- What the Type column shows: long words shortened for the column only.
-- Search still reads the full item type, so "miscellaneous" and "misc" both match.
local SHORT_TYPE = { Miscellaneous = L["Misc."] }
function ns:TypeLabel(rec)
	local t = ns:TypeText(rec)
	return SHORT_TYPE[t] or t
end

-- Type column text: Blizzard's subtype, except where it is unhelpful.
function ns:TypeText(rec)
	local sub = rec.itemSubType or rec.itemType or ""
	-- (1.7.0-beta6) Split Gear by Binding's sections are Gear too
	local own = rec.ownCat or rec.cat
	if (own == "Gear" or ns.PARENT_CAT[own] == "Gear") and sub == "Miscellaneous" then return ns:SlotText(rec) ~= "" and ns:SlotText(rec) or sub end
	if sub == "Junk" and (rec.quality or 1) > 0 then return rec.itemType or "Miscellaneous" end
	return sub
end

------------------------------------------------------------------------
-- Search: plain words match name, type, slot (2.2.0-beta1) and section (the
-- item's own and, if moved, the one it's in now). Shortcuts:
--   boe bop new  q:rare  t:herb  il>20 il<10 il=15
------------------------------------------------------------------------
local QUALITY_NAMES = { poor = 0, common = 1, uncommon = 2, rare = 3, epic = 4, legendary = 5 }
-- (1.5.0-beta9) Consumable keywords: "drink" finds drinks only (not food, which shares the game's Food & Drink type),
-- "food" finds food, and so on, whether or not Split Consumables is on. An item whose name has the word still matches.
local KIND_WORDS = { food = "Food", drink = "Drink", drinks = "Drink", potion = "Potion", potions = "Potion", elixir = "Elixir",
	elixirs = "Elixir", flask = "Flask", flasks = "Flask", scroll = "Scroll", scrolls = "Scroll", bandage = "Bandage", bandages = "Bandage" }
-- The section words a search matches: the item's own category and, if you
-- moved it, the section it's in now (a custom section's name included).
-- (and the names of any gear sets it's in)
local function sectionWords(r)
	local own = ns.CAT_LABEL[r.ownCat or r.cat] or ""
	local now = (ns.Sections and r.cat and ns.Sections:Label(r.cat)) or ns.CAT_LABEL[r.cat] or ""
	local words = (now == own) and own or (own .. " " .. now)
	local sets = ns.GearSets and ns.GearSets:SetsOf(r)
	if sets then words = words .. " " .. table.concat(sets, " ") end
	return words
end
-- (2.2.0-beta1, a player's report: "Search for items like Waist, Off-hand, Head, Legs ... It just shows nothing in the
-- bag even though there are items. It works for finger though.") The slot an item goes in: the Slot column's word and
-- the game's own name for it (what its tooltip says, in the game's language). Search read neither, so it found only
-- the gear whose Type column happens to show the slot (rings, necks, trinkets and held items, whose type is
-- Miscellaneous), never a belt, helm or leggings (Cloth, Leather, Mail, Plate). A name of more than one word is also
-- spelled joined and with a hyphen, so "off hand", "off-hand" and "offhand" all find an off-hand piece.
local SLOT_ALSO = { INVTYPE_HOLDABLE = L["Held In Off-hand"] }   -- the game's English words, if its own string is missing
local function spellings(s)
	s = ns.Lower(s)
	if not s:find("[%s%-]") then return s end
	return s .. " " .. s:gsub("[%s%-]+", "") .. " " .. s:gsub("[%s%-]+", "-") .. " " .. s:gsub("[%s%-]+", " ")
end
local slotCache = {}
local function slotWords(r)
	local loc = r.equipLoc
	if type(loc) ~= "string" or loc == "" then return "" end
	local game = _G[loc]
	if type(game) ~= "string" then game = SLOT_ALSO[loc] or "" end
	local key = loc .. "|" .. game
	local hit = slotCache[key]
	if hit then return hit end
	local own = SLOT_NAME[loc] or ""
	hit = spellings(own) .. " " .. spellings(game) .. " " .. spellings(SLOT_ALSO[loc] or "")
	slotCache[key] = hit
	return hit
end
ns.SearchSlotWords = slotWords   -- (for the tests)
local parseCache, parseCount = {}, 0
function ns:ParseSearch(text)
	text = text or ""
	local cached = parseCache[text]
	if cached then return cached end
	local preds = {}
	for tok in ns.Lower(text or ""):gmatch("%S+") do
		if tok == "boe" then preds[#preds + 1] = function(r) return ns:BindText(r) == "BoE" end
		elseif tok == "bop" then preds[#preds + 1] = function(r) return ns:BindText(r) == "BoP" end
		elseif tok == "new" then preds[#preds + 1] = function(r) return r.isNew end
		elseif KIND_WORDS[tok] then
			local kind, word = KIND_WORDS[tok], tok
			preds[#preds + 1] = function(r) return ns:ConsumableKind(r) == kind or (ns.Lower(r.name or ""):find(word, 1, true) ~= nil) end
		else
			local op, n = tok:match("^il([<>=]=?)(%d+)$")
			if op then
				n = tonumber(n)
				preds[#preds + 1] = function(r)
					local il = r.ilvl or 0
					if op == ">" then return il > n elseif op == "<" then return il < n
					elseif op == ">=" then return il >= n elseif op == "<=" then return il <= n end
					return il == n
				end
			else
				local q = tok:match("^q:(%a+)$")
				local t = tok:match("^t:(.+)$")
				if q then
					local want
					for name, id in pairs(QUALITY_NAMES) do if name:sub(1, #q) == q then want = id end end
					preds[#preds + 1] = function(r) return want ~= nil and r.quality == want end
				elseif t then
					preds[#preds + 1] = function(r) return ns.Lower((r.itemSubType or "") .. " " .. (r.itemType or "") .. " " .. ns:TypeText(r) .. " " .. sectionWords(r)):find(t, 1, true) ~= nil or slotWords(r):find(t, 1, true) ~= nil end
				else
					preds[#preds + 1] = function(r)
						-- Match the full type words, including the one the Type column shows (in full, never shortened).
						-- (2.2.0-beta1) and the slot (slotWords, above)
						return ns.Lower((r.name or "") .. " " .. (r.itemSubType or "") .. " " .. (r.itemType or "") .. " " .. ns:TypeText(r) .. " " .. sectionWords(r)):find(tok, 1, true) ~= nil
							or slotWords(r):find(tok, 1, true) ~= nil
					end
				end
			end
		end
	end
	local fn = function(r)
		for i = 1, #preds do if not preds[i](r) then return false end end
		return true
	end
	if parseCount > 200 then parseCache, parseCount = {}, 0 end
	parseCache[text] = fn; parseCount = parseCount + 1
	return fn
end

------------------------------------------------------------------------
-- Structured filters: { q = {[3]=true}, cat = {Gear=true}, t = {}, bd = {}, w = {}, new = false, text = "" }
--
-- (1.10.0-beta4) Two more: usable (only what your character can use) and rules ({ mode, rows }, Core/Rules.lua, the
-- same rules a custom section has, plus the keys that are only a filter's: section, bag, time in bags). An item
-- passes when it passes every older field AND fits the rules.
--
-- The Filters window shows what "Type / Sections", "Bind", "Where" and "Age" used to be as rules. ns.FoldFilters
-- turns those older fields into rule rows for the window; ns.UnfoldFilters turns them back where it can, when a sheet
-- is saved, so a sheet that only uses what an older version knows is saved the way that version reads it. Both forms
-- mean the same and FilterPredicate reads either, so nothing depends on which one a table is in.
------------------------------------------------------------------------
local function setOf(v, wantNumber)
	local out = {}
	if type(v) == "table" then
		for k, x in pairs(v) do
			local key = (type(k) == "number" and type(x) ~= "boolean") and x or k
			if wantNumber then key = tonumber(key) end
			if key ~= nil and x then out[key] = true end
		end
	end
	return out
end
-- Age window in whole hours, 0 to 9; nil means that end is open.
local function hour(v)
	v = tonumber(v)
	if not v or v ~= math.floor(v) or v < 0 or v > 9 then return nil end
	return v
end
function ns.CleanFilters(f)
	f = type(f) == "table" and f or {}
	local lo, hi = hour(f.ageMin), hour(f.ageMax)
	if lo and hi and lo > hi then lo, hi = hi, lo end
	return { q = setOf(f.q, true), cat = setOf(f.cat), t = setOf(f.t), bd = setOf(f.bd), w = setOf(f.w),
		new = f.new and true or false, text = type(f.text) == "string" and f.text or "", ageMin = lo, ageMax = hi,
		usable = f.usable == true or nil, rules = ns.Rules and ns.Rules.Clean(f.rules) or nil }
end
function ns.EmptyFilters() return ns.CleanFilters(nil) end
-- Drops custom-section categories that aren't in the given sections (a list
-- of { id = ... }), keeping built-in ones. Called only where the profile the
-- filters belong to is known: never against whatever profile happens to be
-- active (an imported profile's sheets belong to that profile).
function ns.PruneFilterCategories(f, customs)
	if not (type(f) == "table" and type(f.cat) == "table") then return f end
	local have = {}
	for _, c in ipairs(customs or {}) do if type(c) == "table" and c.id then have[c.id] = true end end
	for k in pairs(f.cat) do
		if type(k) == "string" and k:match("^c%d+$") and not have[k] then f.cat[k] = nil end
	end
	-- (1.10.0-beta4) and from a Section rule
	if type(f.rules) == "table" and type(f.rules.rows) == "table" then
		for _, row in ipairs(f.rules.rows) do
			if type(row) == "table" and row.k == "sec" and type(row.v) == "table" then
				for i = #row.v, 1, -1 do
					local v = row.v[i]
					if type(v) == "string" and v:match("^c%d+$") and not have[v] then table.remove(row.v, i) end
				end
			end
		end
		f.rules = ns.Rules and ns.Rules.Clean(f.rules) or nil
	end
	return f
end
-- (1.10.0-beta4) Takes one section out of a filter table, whichever form names it: the older box or a Section rule.
-- True when that left a Section filter with nothing, so the table no longer narrows by section.
function ns.DropFilterSection(f, id)
	if type(f) ~= "table" then return false end
	local emptied = false
	if type(f.cat) == "table" and f.cat[id] then
		f.cat[id] = nil
		if not next(f.cat) then emptied = true end
	end
	local rules = f.rules
	if type(rules) == "table" and type(rules.rows) == "table" then
		local changed = false
		for _, row in ipairs(rules.rows) do
			if type(row) == "table" and row.k == "sec" and type(row.v) == "table" then
				for i = #row.v, 1, -1 do
					if row.v[i] == id then
						table.remove(row.v, i); changed = true
						if #row.v == 0 then emptied = true end
					end
				end
			end
		end
		if changed then f.rules = ns.Rules and ns.Rules.Clean(rules) or nil end
	end
	return emptied
end
-- How many filters are on, for the Filter button: each thing ticked counts, in either form (a rule with three
-- sections picked counts three, as three ticked boxes did); a number rule counts one.
function ns.FilterCount(f)
	local n = 0
	for _, key in ipairs({ "q", "cat", "t", "bd", "w" }) do for _ in pairs(f[key]) do n = n + 1 end end
	if f.new then n = n + 1 end
	if f.ageMin or f.ageMax then n = n + 1 end
	if f.usable then n = n + 1 end
	if type(f.rules) == "table" and type(f.rules.rows) == "table" then
		for _, row in ipairs(f.rules.rows) do
			if type(row) == "table" and type(row.v) == "table" and #row.v > 0 then
				local def = ns.Rules and ns.Rules.KEYS[row.k]
				n = n + ((def and def.number) and 1 or #row.v)
			end
		end
	end
	return n
end
-- (1.10.0-beta4) The older fields as rule rows, in place, for the Filters window. Nothing changes in what passes: the
-- older fields all had to pass, and so do rows under "all of these". (Rules set to "any one of these" together with
-- older fields is something no version saves; the rows join the others.)
-- (1.10.0-beta15, the beta14 audit's B14-3) BoU too: the old window never offered it, but the filter always applied
-- it (ns:BindText), so an import can carry it, and the Binding rule has had the choice since beta3. It was dropped
-- when the field became a rule, which widened the filter.
local BD_KEY, KEY_BD = { BoE = "boe", BoP = "bop", BoU = "bou", None = "none" }, { boe = "BoE", bop = "BoP", bou = "BoU", none = "None" }
local BD_ORDER = { "BoE", "BoP", "BoU", "None" }
local function sortedKeys(set)
	local out = {}
	for k in pairs(set) do out[#out + 1] = k end
	table.sort(out, function(a, b) return tostring(a) < tostring(b) end)
	return out
end
function ns.FoldFilters(f)
	if type(f) ~= "table" or not ns.Rules then return f end
	local rows = {}
	if next(f.cat or {}) then rows[#rows + 1] = { k = "sec", v = sortedKeys(f.cat) }; f.cat = {} end
	if next(f.bd or {}) then
		local v = {}
		for _, key in ipairs(BD_ORDER) do if f.bd[key] then v[#v + 1] = BD_KEY[key] end end
		if #v > 0 then rows[#rows + 1] = { k = "bind", v = v } end
		f.bd = {}
	end
	if next(f.w or {}) then rows[#rows + 1] = { k = "bag", v = sortedKeys(f.w) }; f.w = {} end
	if f.ageMin or f.ageMax then
		rows[#rows + 1] = { k = "age", v = { f.ageMin or 0, f.ageMax or ns.Rules.KEYS.age.top } }
		f.ageMin, f.ageMax = nil, nil
	end
	if #rows == 0 then return f end
	local rules = type(f.rules) == "table" and f.rules or { mode = "all", rows = {} }
	for _, row in ipairs(rules.rows or {}) do rows[#rows + 1] = row end
	rules.rows = rows
	f.rules = ns.Rules.Clean(rules)
	return f
end
-- Would folding fit? (A table with a full set of rules AND older fields is something no version saves; it is left as
-- it is, and still filters the same.)
local function foldFits(f)
	local n = type(f.rules) == "table" and type(f.rules.rows) == "table" and #f.rules.rows or 0
	if next(f.cat or {}) then n = n + 1 end
	if next(f.bd or {}) then n = n + 1 end
	if next(f.w or {}) then n = n + 1 end
	if f.ageMin or f.ageMax then n = n + 1 end
	-- (1.10.0-beta13, the beta12 audit's F3) The older fields each narrow the filter. Under "any one of these" a rule
	-- widens it, so they can't join such a group without changing what the filter shows: they stay as they are and
	-- still apply (ns.UnfoldedWords names them for the Filters window). Nothing BagSmith saves has that shape.
	local rows = type(f.rules) == "table" and type(f.rules.rows) == "table" and #f.rules.rows or 0
	if rows > 0 and f.rules.mode == "any" and n > rows then return false end
	-- (1.10.0-beta14, the beta13 re-audit's R4) A rule holds Rules.MAX_VALUES choices. A field with more would lose
	-- the rest when it became one (Rules.Clean cuts the row), so it stays a field: it still applies, whole.
	for _, set in ipairs({ f.cat or {}, f.bd or {}, f.w or {} }) do
		local c = 0
		for _ in pairs(set) do c = c + 1 end
		if c > ns.Rules.MAX_VALUES then return false end
	end
	-- (1.10.0-beta15, B14-3) and a binding the rule has no word for stays in its field, whole, for the same reason
	for key in pairs(f.bd or {}) do if not BD_KEY[key] then return false end end
	return n <= ns.Rules.MAX_ROWS
end
-- The older fields a filter still carries beside its rules (they couldn't be folded in), in the window's words.
function ns.UnfoldedWords(f)
	local out = {}
	if type(f) ~= "table" then return out end
	-- (1.10.0-beta14, R4) Type: item kinds by name, from before sections. No window writes it any more and it never
	-- becomes a rule (a name is not the game's type), but a sheet from long ago or an import can carry it, and it
	-- narrows the filter like the rest: named, wherever the others are.
	if next(f.t or {}) then out[#out + 1] = L["Type"] end
	if next(f.cat or {}) then out[#out + 1] = L["Section"] end
	if next(f.bd or {}) then out[#out + 1] = L["Binding"] end
	if next(f.w or {}) then out[#out + 1] = L["Bag"] end
	if f.ageMin or f.ageMax then out[#out + 1] = L["Time in Bags"] end
	return out
end
local fold = ns.FoldFilters
function ns.FoldFilters(f)
	if type(f) ~= "table" or not ns.Rules or not foldFits(f) then return f end
	return fold(f)
end
-- A copy to save: under "all of these", a Section, Binding, Bag or Time in Bags rule that an older version has a
-- field for goes back to that field (one rule of its kind, not "is not", values that version knows). The rest stays
-- as rules, which an older version leaves out.
function ns.UnfoldFilters(f)
	local out = ns.CleanFilters(f)
	local rules = out.rules
	if not rules or rules.mode == "any" then return out end
	local count = {}
	for _, row in ipairs(rules.rows) do count[row.k] = (count[row.k] or 0) + 1 end
	local keep = {}
	for _, row in ipairs(rules.rows) do
		local done = false
		if count[row.k] == 1 and not row.n then
			if row.k == "sec" and not next(out.cat) then
				for _, v in ipairs(row.v) do out.cat[v] = true end
				done = true
			elseif row.k == "bag" and not next(out.w) then
				for _, v in ipairs(row.v) do out.w[v] = true end
				done = true
			elseif row.k == "bind" and not next(out.bd) then
				local all = true
				for _, v in ipairs(row.v) do if not KEY_BD[v] then all = false end end
				if all then for _, v in ipairs(row.v) do out.bd[KEY_BD[v]] = true end; done = true end
			elseif row.k == "age" and not (out.ageMin or out.ageMax) then
				local lo, hi = row.v[1], row.v[2]
				local top = ns.Rules.KEYS.age.top
				-- (an older version knows whole hours 0 to 9, and an upper end left open)
				if type(lo) == "number" and type(hi) == "number" and lo <= 9 and (hi <= 9 or hi >= top) then
					out.ageMin, out.ageMax = lo, hi <= 9 and hi or nil
					done = true
				end
			end
		end
		if not done then keep[#keep + 1] = row end
	end
	rules.rows = keep
	out.rules = ns.Rules.Clean(rules)
	return out
end
-- sheet (1.10.0-beta5): the tab the filters are for. A filter by section takes an item's section everywhere and, on
-- that tab, the section it's in there (one that only shows on some sheets): either one counts.
function ns:FilterPredicate(f, sheet)
	local text = ns:ParseSearch(f.text)
	local hasQ, hasCat, hasT, hasBd, hasW = next(f.q) ~= nil, next(f.cat) ~= nil, next(f.t) ~= nil, next(f.bd) ~= nil, next(f.w) ~= nil
	-- (1.10.0-beta4) the same rules a custom section has, asked as a filter; and "Usable by Me"
	local Rules = ns.Rules
	local rules = Rules and Rules:HasRules(f.rules) and f.rules or nil
	local usable = f.usable and ns.Usability or nil
	local ctx = sheet and { sheet = sheet } or true
	local S = ns.Sections
	return function(r)
		if usable and usable:IsUnusable(r) then return false end
		if rules and not Rules:Fits(rules, r, ctx) then return false end
		-- (1.10.0-beta14, R4) a quality that isn't known yet fits no chip, as it fits no Quality rule: the chips and the
		-- rule Save as Section... makes of them mean the same
		if hasQ and not ((not Rules or Rules.QualityKnown(r)) and f.q[r.quality]) then return false end
		if hasCat and not (f.cat[r.cat] or (ns.PARENT_CAT[r.cat] and f.cat[ns.PARENT_CAT[r.cat]])) then
			-- (1.10.0-beta5) or the section it's in on this tab, when that is one that only shows on some sheets
			local here = (sheet and S) and S:CatOn(r, sheet) or nil
			if not (here and f.cat[here]) then return false end
		end
		if hasT and not f.t[r.itemSubType or ""] then return false end
		-- (1.10.0-beta13, the beta12 audit's F3) an item whose binding the game hasn't sent yet fits no binding box, as it
		-- fits no Binding rule: before, it counted as No binding here and as nothing once the box became a rule
		if hasBd then
			local b = ns:BindText(r)
			if b == "" then b = (r.isBound or type(r.bindType) == "number") and "None" or nil end
			if not (b and f.bd[b]) then return false end
		end
		if hasW and not f.w[r.where or ""] then return false end
		if f.new and not r.isNew then return false end
		if f.ageMin or f.ageMax then
			-- Only the ends that are set apply ("at least 1 hour" has no upper limit).
			if not r.firstSeen then return false end
			local lo, hi = f.ageMin, f.ageMax
			if lo and hi and lo > hi then lo, hi = hi, lo end
			local age = time() - r.firstSeen
			if lo and age < lo * 3600 then return false end
			if hi and age > hi * 3600 then return false end
		end
		return text(r)
	end
end

-- Relative age from a first-seen timestamp: "now", "5m", "3h", "2d", "3w".
function ns.AgeText(seen)
	if not seen then return "" end
	local d = time() - seen
	if d < 60 then return L["now"] end
	if d < 3600 then return L["%dm"]:format(math.floor(d / 60)) end
	if d < 86400 then return L["%dh"]:format(math.floor(d / 3600)) end
	if d < 86400 * 14 then return L["%dd"]:format(math.floor(d / 86400)) end
	return L["%dw"]:format(math.floor(d / (86400 * 7)))
end

------------------------------------------------------------------------
-- Sorting
------------------------------------------------------------------------
local sorters = {
	quality = function(a, b) if a.quality ~= b.quality then return a.quality > b.quality end return a.name < b.name end,
	name = function(a, b) return a.name < b.name end,
	ilvl = function(a, b) local x, y = a.ilvl or 0, b.ilvl or 0; if x ~= y then return x > y end return a.name < b.name end,
	newest = function(a, b) local x, y = a.firstSeen or 0, b.firstSeen or 0; if x ~= y then return x > y end return a.name < b.name end,
	oldest = function(a, b) local x, y = a.firstSeen or 0, b.firstSeen or 0; if x ~= y then return x < y end return a.name < b.name end,
	-- Off (1.4.0): bag order, bag by bag and slot by slot, so items show where they sit
	off = function(a, b)
		local x, y = a.bagIndex or 99, b.bagIndex or 99
		if x ~= y then return x < y end
		local s, t = a.slot or 0, b.slot or 0
		if s ~= t then return s < t end
		return (a.name or "") < (b.name or "")
	end,
}
function ns:Sorter(mode) return sorters[mode] or sorters.quality end

-- Header-click sorting: any column, either direction. Cleared by picking a
-- sort mode from the toolbar.
local colValue = {
	n = function(r) return r.name end, c = function(r) return r.count or 0 end, il = function(r) return r.ilvl or 0 end,
	rq = function(r) return r.minLevel or 0 end, t = function(r) return ns:TypeText(r) end, sl = function(r) return ns:SlotText(r) end,
	bd = function(r) return ns:BindText(r) end, v = function(r) return (r.sellPrice or 0) * (r.count or 1) end, w = function(r) return r.where or "" end,
	age = function(r) return -(r.firstSeen or 0) end,
	ah = function(r) return ns.AH:StackValue(r) or -1 end,   -- unscanned items sort below the cheapest
	jk = function(r) return ns.Junk and ns.Junk:IsJunk(r) and 1 or 0 end,   -- junk first
	fv = function(r) return ns.Marks and ns.Marks:IsFavorite(r.itemID) and 1 or 0 end,   -- favorites first
	cc = function(r) return ns.Marks and (ns.Marks:IsTracked(r.itemID) or ns.Marks:IsBuiltInCurrency(r)) and 1 or 0 end,   -- currencies first
}
-- (1.12.0-beta7, the beta6 re-audit's B6-A1) The header sort a window is using right now: its colSort, unless that is
-- a registered column that can't show at the moment (an addon's column switched off after its failures, Pawn's with
-- its advisor off). Such a column has left the row, and beta6 went on sorting by it all the same: every item read
-- as "nothing", so the list fell to name order while the Sort button still named the column. Now the window sorts by
-- its configured sort while the column is away and says so. The choice itself (st.colSort) is kept, not cleared: when
-- the column comes back (Pawn's advisor switched on again) its sort comes back with it. Everything that asks "is
-- this window sorted by a header?" asks here.
-- (1.12.1-beta1, the beta7 re-audit's advisory and what was found beside it) Nor a column the asking window does
-- not have as it is set up now. The bags and Global Inventory are one window with one colSort, so a sort chosen on
-- one side used to follow to the other whether or not that side had the column: the bags sorted by Pawn's heading
-- gave Global Inventory "Sort: Pawn" and a list in name order (Pawn answers nothing there); by Favorite, Age, Junk
-- or Currency, or a column unticked in Global Columns, a sort with no heading to show for it; and Global Inventory
-- sorted by Who put "Sort: Who" on the bags. Now a header sort counts only in a window that has its column
-- (View:OffersColumn: ticked and able to show, or one of Global Inventory's own), and the window otherwise uses its
-- configured sort and says so. As before, the choice is kept: back on the side that has the column, or with the
-- column ticked again, its sort is as it was. A column a narrow window has set aside for room is still the
-- window's and keeps its sort; so does Icons view, which draws no columns. `view`: the window asking; without one
-- only the first rule applies.
function ns:ActiveColSort(st, view)
	st = st or ns.ui
	local cs = st.colSort
	if not cs then return nil end
	if ns.Columns and ns.Columns:Get(cs.key) and not ns.Columns:Usable(cs.key) then return nil end
	if view and view.OffersColumn and not view:OffersColumn(cs.key) then return nil end
	return cs
end
function ns:CurrentSorter(st, sortMode, view)
	st = st or ns.ui
	local cs = ns:ActiveColSort(st, view)
	-- (1.12.0-beta1) a registered column (Core/Columns.lua) sorts by the number it gives for an item
	local get = cs and colValue[cs.key]
	-- (1.12.0-beta6, the beta5 re-audit's B5-2) Each record is asked once for the life of this comparator, and that
	-- answer is the one every later comparison uses. A column can switch itself off part way through a sort (its
	-- fifth failure): asked again, the records already compared would then all read 0, the order being sorted would
	-- stop being one order, and table.sort fails on that. A comparator is made afresh for each layout, so nothing here
	-- outlives it.
	if cs and not get and ns.Columns and ns.Columns:Get(cs.key) then
		local key, seen = cs.key, {}
		get = function(r)
			local v = seen[r]
			if v == nil then v = ns.Columns:SortValue(key, r); seen[r] = v end
			return v
		end
	end
	-- (2.0.0-beta33, the beta32 audit's BS32-01) AH Price the same: each record's price is asked once for the life of
	-- this comparator, so the order sorted is one order, whatever another addon's source does part way through (a source
	-- that fails stops answering at once and is switched off only at the frame's end: Core/AH.lua). It was asked on
	-- every comparison.
	-- (2.0.0-beta34, the beta33 re-audit's BS33-01) and from the source in use when the comparator was made, for every
	-- record. Sources now arrive and leave only at a frame's end (Core/AH.lua), so what is left that could change the
	-- source during a sort is the setting itself changed from inside a callback; even then one sort is one source's,
	-- the change redraws, and the next sort uses the new one
	if cs and cs.key == "ah" and get then
		local k, seen = ns.AH and ns.AH:Source(), {}
		get = function(r)
			local v = seen[r]
			if v == nil then v = ns.AH:StackValueFrom(k, r) or -1; seen[r] = v end   -- unscanned below the cheapest
			return v
		end
	end
	if not get then return ns:Sorter(sortMode or ns.db.sort) end
	local asc = cs.dir == "asc"
	return function(a, b)
		local x, y = get(a), get(b)
		if x == y then return a.name < b.name end
		if asc then return x < y else return x > y end
	end
end
function ns:SortByColumn(st, key)
	st = st or ns.ui
	local cs = st.colSort
	if cs and cs.key == key then cs.dir = cs.dir == "asc" and "desc" or "asc"
	else st.colSort = { key = key, dir = (key == "n" or key == "t" or key == "w" or key == "sl" or key == "bd") and "asc" or "desc" } end
end

------------------------------------------------------------------------
-- Lanes
------------------------------------------------------------------------
-- Returns lane id and label for a record under the given grouping.
function ns:LaneOf(rec, grp, opts)
	if opts.reagentLane and ns:IsReagentBag(rec.bag) then return "~rb", opts.reagentName or L["Reagent Bag Slot"], true end
	-- Keys: their own section in By Type always (at their Section Order place);
	-- in All and By Bag only with Keys in Their Own Section.
	if rec.cat == "Keys" and (ns.db.keys or grp == "type") then return "~ky", L["Keys"], true end
	if grp == "type" then
		-- (1.10.0-beta5) its section on the tab being drawn (opts.sheet)
		local cat = (opts.sheet and ns.Sections) and ns.Sections:CatOn(rec, opts.sheet) or rec.cat
		return cat, (ns.Sections and ns.Sections:Label(cat)) or ns.CAT_LABEL[cat] or cat, false
	end
	if grp == "bag" then return "bag:" .. tostring(rec.bag), rec.where or tostring(rec.bag), false end
	return "", "", false
end

function ns:BuildLanes(records, grp, opts)
	local lanes, byId = {}, {}
	for _, rec in ipairs(records) do
		local id, label, pinned = ns:LaneOf(rec, grp, opts)
		local lane = byId[id]
		if not lane then
			lane = { id = id, label = label, pinned = pinned, items = {}, bagIndex = rec.bagIndex or 0 }
			byId[id] = lane
			lanes[#lanes + 1] = lane
		end
		lane.items[#lane.items + 1] = rec
	end
	local order = ns.db.laneOrder
	local function rank(l)
		local i = ns.IndexOf(order, l.id)
		return i or 999
	end
	table.sort(lanes, function(a, b)
		if grp == "type" then return rank(a) < rank(b) end
		if a.pinned ~= b.pinned then return not a.pinned end
		if a.pinned then return rank(a) < rank(b) end
		return a.bagIndex < b.bagIndex
	end)
	local sorter = opts.sorter or ns:CurrentSorter()
	for _, lane in ipairs(lanes) do table.sort(lane.items, sorter); ns:SplitsBeside(lane.items) end
	return lanes
end

-- (2.4.0-beta5, Shweep: "at least visually for 'by section' especially can we show a split beside it's matching item")
-- A stack you split off (ns.splitApart) follows its own item's row in a sorted list, whatever the sort: with Sort: Off
-- or a header sort (Qty, Value, AH Price) a stack of 5 sorted away from the 22 it came from. Right after the last row
-- of its item in the same list; where its item has no other row there, it keeps its sorted place. In place.
function ns:SplitsBeside(items)
	if not (items and ns.splitApart and next(ns.splitApart)) then return end
	local function keyOf(r) return not r.empty and r.itemID and ns.MergeKey(r) or nil end
	local homeAt, any = {}, false
	for i, r in ipairs(items) do
		local k = keyOf(r)
		if k then if ns:SplitApart(r) then any = true else homeAt[k] = i end end
	end
	if not any then return end
	local follow = {}
	for _, r in ipairs(items) do
		local k = keyOf(r)
		if k and homeAt[k] and ns:SplitApart(r) then follow[k] = follow[k] or {}; table.insert(follow[k], r) end
	end
	local out = {}
	for i, r in ipairs(items) do
		local k = keyOf(r)
		if not (k and homeAt[k] and ns:SplitApart(r)) then
			out[#out + 1] = r
			if k and homeAt[k] == i and follow[k] then for _, f in ipairs(follow[k]) do out[#out + 1] = f end end
		end
	end
	for i = 1, #out do items[i] = out[i] end
end

-- Merge Stacks joins stacks of the same stackable item. Items that don't
-- stack (gear, and random-suffix pieces like "...of the Bear" / "...of the
-- Eagle", which share an item ID) keep their own rows. Used for showing,
-- totals, arrivals and dismissing "new", so they always agree.
-- (1.7.2-beta1, a player's request via Shweep) Soul Shards join too: the game keeps one to a slot, but every one is
-- the same (soulbound, no charges or states), so they show once with the total. Nothing wider: other one-to-a-slot
-- items can differ while looking alike (a lockbox picked or not, charges, bound or not).
local ALL_ALIKE = { [6265] = true }   -- Soul Shard
ns.MERGE_ALIKE = ALL_ALIKE
-- (1.7.2-beta2, Shweep) Items that never leave your bags: soulbound, and the bank won't take them either (Soul
-- Shards). A merged row of them starts no follow-up at the bank, the mailbox or a trade: the game refuses the one
-- clicked, and the rest would only report "nothing moved".
ns.STAYS_IN_BAGS = { [6265] = true }   -- Soul Shard
-- (1.7.2, the 1.7.2-beta2 audit's F1) The one check for "can a merged row's other stacks follow it": the follow-up
-- (Drop:MoveRest) and the bank tooltip's "Right-click: move all" hint both ask it, so they can't disagree.
function ns.CanMoveRest(itemID) return not ns.STAYS_IN_BAGS[itemID] end
function ns.MergeKey(r)
	if ALL_ALIKE[r.itemID] then return tostring(r.itemID) .. ":" .. tostring(r.quality) end
	local stackable = (r.maxStack and r.maxStack > 1) or (r.maxStack == nil and (r.equipLoc == nil or r.equipLoc == ""))
	if stackable then return tostring(r.itemID) .. ":" .. tostring(r.quality) end
	return "slot:" .. tostring(r.bag) .. ":" .. tostring(r.slot) .. ":" .. tostring(r.itemID)
end
