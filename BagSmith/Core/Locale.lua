--[[
	BagSmith - Core/Locale.lua (2.8.0)
	BagSmith in other languages. This is the first of BagSmith's files, so every other one can use it as it is read.

	How it works. The English text is the key: a file writes L["Mark as Junk"] and gets it in the language in use, or the
	English itself where that language has no words for it yet. So nothing can come out blank, and a translation that is
	half done is half English, never broken.

	The translations are one file per language in Locales/, listed in the TOC right after this file. Every language the
	game comes in has one, ready to be filled in. They are made, kept up to date and checked with tools/locales.py, and
	TRANSLATING.md (in the repository) says how to help with one.

	Which language: Settings > General > Language. "Game Language", the default, follows the game. The choice is one per
	account (BagSmithDB.language) and takes a reload, since most of BagSmith's text is read once, as its files load. The
	TOC's LoadSavedVariablesFirst is what lets the choice be read this early.

	A language marked draft (made without a speaker of it reading it through) is only ever used when it is chosen by
	hand: it is never put in front of someone for having the game in that language.

	Not translated, on purpose: the What's New cards, what /bs check and the other support commands print, and what
	plugin authors read. Item names, item types and the game's own words come from the game, in the game's language.
--]]

local _, ns = ...
ns.filesRead = ns.filesRead or {}; ns.filesRead["Core/Locale.lua"] = true   -- (the load check, Core/Init.lua)

local Locale = {}
ns.Locale = Locale

local function text(v) return type(v) == "string" and v ~= "" and v or nil end
-- The language chosen in Settings, or nil for the game's.
function Locale:Chosen()
	local db = rawget(_G, "BagSmithDB")
	return type(db) == "table" and text(db.language) or nil
end
Locale.game = type(GetLocale) == "function" and text(GetLocale()) or "enUS"
Locale.asked = Locale:Chosen()              -- what was chosen when the files were read: what is in use until a reload
Locale.wanted = Locale.asked or Locale.game
Locale.TEST = "test"
Locale.BORROWS = { esMX = "esES" }          -- no words of its own: another's first, its own over them
Locale.list = {}                            -- the languages with something in their file, in the TOC's order
Locale.byCode = {}

-- The Test Language: BagSmith's own words with accents, about a third longer and between brackets. English on the screen
-- is then text that can't be translated yet, and words that don't fit are words a longer language won't fit either.
-- Offered in betas only.
local version = C_AddOns and C_AddOns.GetAddOnMetadata and C_AddOns.GetAddOnMetadata(..., "Version") or ""
Locale.testable = type(version) == "string" and (version:find("beta", 1, true) ~= nil or version == "dev")

------------------------------------------------------------------------
-- The words
------------------------------------------------------------------------
local words = {}     -- the English -> the translation (or, for a plural, its list of forms)
Locale.words = words
Locale.count = 0

-- Two English words spelled alike can need two translations: L["Back@slot"] is the back a cloak goes on, L["Back"] the
-- button. What follows the @ is for the translator and never shows.
local function english(key) return (key:gsub("@%l+$", "")) end

local ACCENT = { a = "á", e = "é", i = "í", o = "ó", u = "ú", A = "Á", E = "É", I = "Í", O = "Ó", U = "Ú", n = "ñ", c = "ç" }
-- Pieces that must stay as they are: placeholders, colors, pictures, links, line ends, and slash commands.
local KEEP = { "^%%[%d%$%.%-%+ ]*[%a%%]", "^|c%x%x%x%x%x%x%x%x", "^|T.-|t", "^|A.-|a", "^|H.-|h", "^|[hrn]", "^/%l+" }
function Locale.TestText(key)
	local s = english(key)
	if not s:find("%a") then return s end
	local out, letters, at = {}, 0, 1
	while at <= #s do
		local piece
		for _, pattern in ipairs(KEEP) do
			piece = s:match(pattern, at)
			if piece then break end
		end
		if not piece then
			piece = s:sub(at, at)
			letters = letters + 1
			out[#out + 1] = ACCENT[piece] or piece
		else
			out[#out + 1] = piece
		end
		at = at + #piece
	end
	return "[" .. table.concat(out) .. (letters > 3 and (" " .. ("~"):rep(math.ceil(letters * 0.3))) or "") .. "]"
end

local function say(key)
	if Locale.wanted == Locale.TEST and Locale.testable then return Locale.TestText(key) end
	return text(words[key]) or english(key)
end
-- L["Mark as Junk"]. Each is worked out once.
ns.L = setmetatable({}, { __index = function(t, key)
	local v = say(key)
	rawset(t, key, v)
	return v
end })
-- Words that are kept in English and shown translated somewhere else, with L[...]: this only marks them, so that
-- tools/locales.py finds them.
function ns.Mark(s) return s end

------------------------------------------------------------------------
-- Counting: "1 item", "5 items"
------------------------------------------------------------------------
-- Which form a number takes. English and most others have two; Russian has three (1 предмет, 2 предмета, 5 предметов),
-- Korean and Chinese one. French and Brazilian Portuguese count 0 with 1.
local function two(n) return n == 1 and 1 or 2 end
local function twoWithZero(n) return (n == 0 or n == 1) and 1 or 2 end
Locale.PLURAL = {
	frFR = twoWithZero, ptBR = twoWithZero,
	koKR = function() return 1 end, zhCN = function() return 1 end, zhTW = function() return 1 end,
	ruRU = function(n)
		local ten, hundred = n % 10, n % 100
		if ten == 1 and hundred ~= 11 then return 1 end
		if ten >= 2 and ten <= 4 and not (hundred >= 12 and hundred <= 14) then return 2 end
		return 3
	end,
}
-- The right one of two phrases for a number, still to be formatted: ns.LN("%d item", "%d items", n):format(n). A
-- translation gives its two forms under the two English ones, or all its forms as a list under the second:
-- L["%d items"] = { "%d предмет", "%d предмета", "%d предметов" }.
function ns.LN(one, many, n)
	n = math.abs(tonumber(n) or 0)
	if Locale.wanted == Locale.TEST and Locale.testable then return ns.L[n == 1 and one or many] end
	local forms = words[many]
	local at = (Locale.PLURAL[Locale.wanted] or two)(n)
	if type(forms) == "table" then return forms[at] or forms[#forms] end
	if at == 1 and text(words[one]) then return words[one] end
	return text(forms) or english(n == 1 and one or many)
end

------------------------------------------------------------------------
-- The languages
------------------------------------------------------------------------
-- What a language's file starts with. name: what the language calls itself; info: { english = its English name, draft =
-- not read through by a speaker yet, by = who made it }. Answers the table to write the translations into, or nil when
-- there is nothing to do with them, and the file stops there. A blank translation is one that isn't done yet.
-- (2.8.0-beta2) BagSmith comes with a file for every language the game has, so that anyone can start one with what they
-- have installed. Most have nothing in them yet, and those are never offered: a draft is in the list from its first
-- translated line on (or when it is the one picked). So a draft's lines are gone through even when it isn't in use.
function ns.Language(code, name, info)
	info = info or {}
	local lang = { code = code, name = name, english = info.english or name, draft = info.draft and true or false, by = info.by }
	local function list()
		if Locale.byCode[code] then return end
		Locale.list[#Locale.list + 1] = lang
		Locale.byCode[code] = lang
	end
	if not lang.draft or code == Locale.asked then list() end
	local used = code == Locale.wanted or code == Locale.BORROWS[Locale.wanted]
	if lang.draft and not Locale.asked then used = false end
	if not used and Locale.byCode[code] then return nil end
	return setmetatable({}, { __newindex = function(_, key, v)
		if v == "" or not used and Locale.byCode[code] then return end
		local ok = text(v) ~= nil
		if type(v) == "table" then
			ok = #v > 0
			for _, form in ipairs(v) do if not text(form) then ok = false end end
		end
		if type(key) ~= "string" or not ok then return end
		list()
		if not used then return end
		if words[key] == nil then Locale.count = Locale.count + 1
		elseif code ~= Locale.wanted then return end   -- borrowed words never replace the language's own, whichever file came first
		words[key] = v
	end })
end

-- The language BagSmith is in: "enUS" while there are no words for the one that is wanted.
function Locale:Current()
	if self.wanted == self.TEST then return self.testable and self.TEST or "enUS" end
	return self.count > 0 and self.wanted or "enUS"
end
-- What a language is called in the list: "Русский (Russian)".
function Locale:NameOf(code)
	local lang = self.byCode[code]
	if not lang then return "English" end
	return lang.name == lang.english and lang.name or ("%s (%s)"):format(lang.name, lang.english)
end
-- The choices for Settings, { key, label }, "" for the game's language; nothing while there is only English.
function Locale:Choices()
	local L, out = ns.L, {}
	if #self.list == 0 and not self.testable then return out end
	out[1] = { "", L["Game Language"] }
	out[2] = { "enUS", "English" }
	for _, lang in ipairs(self.list) do
		out[#out + 1] = { lang.code, lang.draft and L["%s, draft"]:format(self:NameOf(lang.code)) or self:NameOf(lang.code) }
	end
	if self.testable then out[#out + 1] = { self.TEST, "Test Language" } end
	return out
end
-- Chosen in Settings: kept, and in use after a reload.
function Locale:Choose(code)
	if type(BagSmithDB) ~= "table" then return false end
	code = text(code)
	if code and code ~= "enUS" and not self.byCode[code] and not (code == self.TEST and self.testable) then return false end
	BagSmithDB.language = code
	self.picked = true
	return true
end
-- Whether the choice made is not the one in use yet.
function Locale:NeedsReload() return self:Chosen() ~= self.asked end
-- A choice saved earlier that wasn't there to read when BagSmith's files loaded (/bs check says so): the client doesn't
-- know LoadSavedVariablesFirst, and a reload changes nothing.
function Locale:Unread() return self:NeedsReload() and not self.picked end
-- One line for /bs check.
function Locale:Line()
	return ("game %s, chosen %s, in use %s, %d phrases%s"):format(self.game, self:Chosen() or "the game's", self:Current(), self.count,
		self:Unread() and " (the choice could not be read in time)" or "")
end

------------------------------------------------------------------------
-- The letters
------------------------------------------------------------------------
-- The game's text on a client in one language has no letters of another alphabet in a font given by its file, which is
-- how BagSmith's text sizes and fonts are made (Core/Fonts.lua). A font family has a file for each alphabet: BagSmith's
-- fonts are families while its language is written in an alphabet the game's isn't.
Locale.ALPHABET = { ruRU = "russian", koKR = "korean", zhCN = "simplifiedchinese", zhTW = "traditionalchinese" }
Locale.FILES = {   -- the game's own files, on every client
	roman = "Fonts\\FRIZQT__.TTF", russian = "Fonts\\FRIZQT___CYR.TTF", korean = "Fonts\\2002.TTF",
	simplifiedchinese = "Fonts\\ARKai_T.ttf", traditionalchinese = "Fonts\\blei00d.TTF",
}
Locale.ALPHABETS = { "roman", "russian", "korean", "simplifiedchinese", "traditionalchinese" }
function Locale:Alphabet(code) return self.ALPHABET[code or self:Current()] or "roman" end
-- The alphabet to add to the game's, or nil when the game's own fonts have every letter.
function Locale:OtherAlphabet()
	local own = self:Alphabet()
	if own == "roman" or own == self:Alphabet(self.game) then return nil end
	return own
end

-- Small letters, in the alphabets BagSmith is written in: the game's lower() knows A to Z only, so a search for "меч"
-- didn't find "Меч", nor "épée" "Épée".
local LOWER = {}
do
	local function run(lead, from, to, toLead, shift)
		for b = from, to do LOWER[string.char(lead, b)] = string.char(toLead, b + shift) end
	end
	run(0xC3, 0x80, 0x96, 0xC3, 0x20); run(0xC3, 0x98, 0x9E, 0xC3, 0x20)   -- À to Þ, without the ×
	run(0xD0, 0x90, 0x9F, 0xD0, 0x20)                                       -- А to П
	run(0xD0, 0xA0, 0xAF, 0xD1, -0x20)                                      -- Р to Я
	run(0xD0, 0x80, 0x8F, 0xD1, 0x10)                                       -- Ё and its neighbours
end
function ns.Lower(s)
	s = s:lower()
	if not s:find("[\195\208]") then return s end
	return (s:gsub("[\195\208][\128-\191]", LOWER))
end
-- The first letter alone, made a capital or a small one: words BagSmith puts first in a line or in the middle of one.
local UPPER = {}
for big, small in pairs(LOWER) do UPPER[small] = big end
local function firstLetter(s) return s:match("^[%z\1-\127\194-\244][\128-\191]*") or "" end
function ns.Capital(s) local c = firstLetter(s); return (UPPER[c] or c:upper()) .. s:sub(#c + 1) end
-- (Uncapital, and Small for the whole of a name: "in your herb bag". German keeps its nouns' capitals anywhere.)
function ns.Uncapital(s)
	if Locale:Current() == "deDE" then return s end
	local c = firstLetter(s)
	return ns.Lower(c) .. s:sub(#c + 1)
end
function ns.Small(s) return Locale:Current() == "deDE" and s or ns.Lower(s) end
