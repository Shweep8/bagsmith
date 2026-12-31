-- (2.8.0-beta1) BagSmith in other languages: which one is used, what shows when a phrase isn't translated, counting,
-- the 'Language' setting, the letters of other alphabets, and that nothing translated is ever saved or compared.
-- What every window shows in another language is in core_2_8_0_language_sweep_tests.lua.
local function readAll(p) local f = assert(io.open(p, "rb")); local t = f:read("*a"); f:close(); return t end
local function settle(M, k) for _ = 1, k or 4 do M.runTimers() end end
local RU, DE = { english = "Russian" }, { english = "German" }
-- opts: game (the client's language), db (what is saved), langs(ns) (the language files, read where the TOC would read
-- them), version, before(M), shipped (true: with the language files BagSmith comes with, which are left out otherwise, so that
-- what is checked here doesn't change as translations come in)
local function boot(opts)
	opts = opts or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.faithfulEditBox = true
	_G.CreateFontFamily = nil
	_G.GetLocale = function() return opts.game or "enUS" end
	local meta = _G.C_AddOns.GetAddOnMetadata
	_G.C_AddOns.GetAddOnMetadata = function(a, k) if k == "Version" then return opts.version or "2.8.0" end return meta(a, k) end
	M.sizes[0] = 16
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, type = "Trade Goods", sub = "Cloth", price = 10 })
	M.put(0, 2, { id = 25, name = "Worn Shortsword", q = 1, count = 1, stack = 1, class = 2, subclass = 7, type = "Weapon", sub = "One-Handed Swords", price = 7, equip = "INVTYPE_WEAPON" })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", view = "list", grp = "type" } }, whatsNewSeen = "2.8.0", quickOffered = true }
	for k, v in pairs(opts.db or {}) do _G.BagSmithDB[k] = v end
	if opts.before then opts.before(M) end
	local real = loadfile
	_G.loadfile = function(p)
		if p:find("Locales/", 1, true) and not opts.shipped then
			local file = p:match("Locales/.*")   -- left out, and marked as read
			return function(a, ns) ns.filesRead = ns.filesRead or {}; ns.filesRead[file] = true end
		end
		if p:find("Locales/", 1, true) and opts.write then   -- as a translator changed it
			local s = opts.write(p:match("Locales/(.-)%.lua"), readAll(p))
			if s then return (loadstring or load)(s, "@" .. p) end
		end
		local chunk, err = real(p)
		if chunk and opts.langs and p:find("Core/Init.lua", 1, true) then
			return function(a, ns) opts.langs(ns); return chunk(a, ns) end
		end
		return chunk, err
	end
	local n = M.loadAddon("BagSmith")
	_G.loadfile = real
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); settle(M)
	return n, M
end
local function russian(info)
	return function(ns)
		local L = ns.Language("ruRU", "Русский", info or RU)
		if not L then return end
		L["Mark as Junk"] = "Пометить как хлам"
		L["Search"] = ""
		L["%d item"] = "один %d"
		L["%d items"] = { "%d предмет", "%d предмета", "%d предметов" }
		L["Trade Goods"] = "Материалы"; L["Gear"] = "Снаряжение"; L["Language"] = "Язык"; L["General"] = "Общие"
		L["Tooltips"] = "Подсказки"
	end
end

------------------------------------------------------------------------
-- Which language, and what shows without words for it
------------------------------------------------------------------------
do
	local n = boot()
	local Lo = n.Locale
	check(Lo:Current() == "enUS" and n.L["Mark as Junk"] == "Mark as Junk", "an English game: English, as ever")
	check(n.L["Back@slot"] == "Back" and n.L["Type@keyboard"] == "Type", "the translator's hint after the @ never shows")
	check(#Lo:Choices() == 0, "no languages in a release: no list to choose from")
	check(Lo:OtherAlphabet() == nil and n.Fonts:Families() == false, "and the fonts are what they were")
	check(n.L["never written anywhere %s"] == "never written anywhere %s", "a phrase nobody translated is its English")
end
do
	local n = boot({ game = "ruRU", langs = russian() })
	check(n.Locale:Current() == "ruRU" and n.L["Mark as Junk"] == "Пометить как хлам", "a Russian game with a Russian file: Russian without choosing it")
	check(n.L["Search"] == "Search" and n.L["Sell Marked"] == "Sell Marked", "a blank line and a missing one show in English")
	check(n.Locale:OtherAlphabet() == nil, "and the game's own fonts have its letters")
end
do
	-- a file just made with tools/locales.py: every line blank
	local n = boot({ game = "ruRU", langs = function(ns)
		local L = ns.Language("ruRU", "Русский", RU)
		L["Mark as Junk"] = ""; L["Search"] = ""; L["%d items"] = { "", "", "" }
	end })
	check(n.Locale.count == 0 and n.Locale:Current() == "enUS" and n.L["Search"] == "Search" and n.LN("%d item", "%d items", 5) == "%d items", "a file with nothing filled in yet: BagSmith is in English, and says so")
end
do
	local n = boot({ langs = russian() })
	check(n.Locale:Current() == "enUS" and n.L["Mark as Junk"] == "Mark as Junk", "an English game with a Russian file there: English")
	local c = n.Locale:Choices()
	check(#c == 3 and c[1][1] == "" and c[1][2] == "Game Language" and c[2][1] == "enUS" and c[3][1] == "ruRU" and c[3][2] == "Русский (Russian)",
		"the list: Game Language, English, then each language by its own name and its English one")
	n = boot({ langs = russian(), db = { language = "ruRU" } })
	check(n.Locale:Current() == "ruRU" and n.L["Mark as Junk"] == "Пометить как хлам", "chosen by hand: Russian in an English game")
	n = boot({ game = "ruRU", langs = russian(), db = { language = "enUS" } })
	check(n.Locale:Current() == "enUS" and n.L["Mark as Junk"] == "Mark as Junk", "English chosen in a Russian game: English")
	n = boot({ db = { language = "ruRU" } })
	check(n.Locale:Current() == "enUS" and n.L["Mark as Junk"] == "Mark as Junk", "a chosen language whose file is gone: English, no error")
	n = boot({ db = { language = 7 } })
	check(n.Locale:Current() == "enUS", "nonsense saved for it: English, no error")
end
do   -- a draft
	local draft = { english = "Russian", draft = true }
	local n = boot({ game = "ruRU", langs = russian(draft) })
	check(n.Locale:Current() == "enUS" and n.L["Mark as Junk"] == "Mark as Junk", "a draft is never used without being chosen, not even in a Russian game")
	check(n.Locale:Choices()[3][2] == "Русский (Russian), draft", "the list says it is a draft")
	n = boot({ game = "ruRU", langs = russian(draft), db = { language = "ruRU" } })
	check(n.Locale:Current() == "ruRU", "chosen, it is used")
end
do   -- Latin American Spanish borrows Spain's words, whichever file is read first
	for _, mxFirst in ipairs({ true, false }) do
		local n = boot({ game = "esMX", langs = function(ns)
			local function mx() local L = ns.Language("esMX", "Español (Latinoamérica)"); if L then L["Junk"] = "Basura MX" end end
			local function es() local L = ns.Language("esES", "Español"); if L then L["Junk"] = "Basura ES"; L["Search"] = "Buscar" end end
			if mxFirst then mx(); es() else es(); mx() end
		end })
		check(n.L["Junk"] == "Basura MX" and n.L["Search"] == "Buscar" and n.Locale:Current() == "esMX",
			"Latin American Spanish: its own words, and Spain's for the rest" .. (mxFirst and " (its file read first)" or ""))
	end
end

------------------------------------------------------------------------
-- Counting
------------------------------------------------------------------------
do
	local n = boot()
	local function say(k) return n.LN("%d item", "%d items", k):format(k) end
	check(say(1) == "1 item" and say(0) == "0 items" and say(5) == "5 items", "English: 1 item, 0 items, 5 items")
	n = boot({ game = "ruRU", langs = russian() })
	local want = { [1] = "1 предмет", [2] = "2 предмета", [4] = "4 предмета", [5] = "5 предметов", [11] = "11 предметов", [12] = "12 предметов", [21] = "21 предмет", [22] = "22 предмета", [111] = "111 предметов", [0] = "0 предметов" }
	for k, w in pairs(want) do check(say(k) == w, ("Russian: %s (got %s)"):format(w, say(k))) end
	n = boot({ game = "frFR", langs = function(ns) local L = ns.Language("frFR", "Français"); L["%d item"] = "%d objet"; L["%d items"] = "%d objets" end })
	check(say(0) == "0 objet" and say(1) == "1 objet" and say(2) == "2 objets", "French: 0 counts with 1")
	n = boot({ game = "koKR", langs = function(ns) local L = ns.Language("koKR", "한국어"); L["%d items"] = "아이템 %d개" end })
	check(say(1) == "아이템 1개" and say(9) == "아이템 9개", "Korean: one form for every number")
	n = boot({ game = "deDE", langs = function(ns) local L = ns.Language("deDE", "Deutsch"); L["%d items"] = "%d Gegenstände" end })
	check(say(3) == "3 Gegenstände" and say(1) == "1 Gegenstände", "a single form not translated yet: the language's other one, not English")
	n = boot({ game = "ruRU", langs = function(ns) local L = ns.Language("ruRU", "Русский"); L["%d items"] = { "%d предмет", "", "%d предметов" } end })
	check(say(1) == "1 item" and say(5) == "5 items", "a half filled list of forms isn't used: English, not a blank")
end

------------------------------------------------------------------------
-- Letters: small, capital, first
------------------------------------------------------------------------
do
	local n = boot()
	check(n.Lower("Épée ÇA Ñandú") == "épée ça ñandú" and n.Lower("МЕЧ Ёлка Яд") == "меч ёлка яд" and n.Lower("Herb Bag 3×") == "herb bag 3×", "small letters with accents and in Russian")
	check(n.Capital("épée") == "Épée" and n.Capital("ящик") == "Ящик" and n.Capital("bag") == "Bag" and n.Capital("") == "", "a first capital")
	check(n.Uncapital("Рюкзак") == "рюкзак" and n.Uncapital("Bag Bar") == "bag Bar" and n.Small("Herb Bag") == "herb bag", "a first small letter, and a whole name in small ones")
	n = boot({ game = "deDE", langs = function(ns) local L = ns.Language("deDE", "Deutsch"); L["Junk"] = "Plunder" end })
	check(n.Small("Kräuterbeutel") == "Kräuterbeutel" and n.Uncapital("Kräuterbeutel") == "Kräuterbeutel", "German nouns keep their capitals")
	check(n.AndList({ "a", "b", "c" }) == "a, b and c" or n.AndList({ "a", "b", "c" }) == "a, b, and c", "a list ends with and")
	local list = n.AndList({ "a" }); check(list == "a", "a list of one is that one")
	check(n.Facts("a", nil, "b") == "a, b", "facts on one line, skipping what there isn't")
end

------------------------------------------------------------------------
-- The setting
------------------------------------------------------------------------
do
	local toc = readAll("BagSmith/BagSmith.toc")
	check(toc:find("## LoadSavedVariablesFirst: 1", 1, true) ~= nil, "the choice can be read as the files load")
	check(toc:find("Core\\Locale.lua", 1, true) < toc:find("Core\\Init.lua", 1, true), "the words come before every file that uses them")
	local n, M = boot({ langs = russian() })
	local Lo, P = n.Locale, n.SettingsPanel
	P:Show(); P:ShowPage("general"); settle(M)
	local row
	for _, r in ipairs(P.active or P.rows or {}) do if r.key == "language" then row = r end end
	local function shown(text)
		for _, f in ipairs(M.frames) do for _, r in ipairs(f.regions or {}) do if r.text == text and f:IsShown() then return r end end if f.text == text and f:IsShown() then return f end end
	end
	check(shown("Language") ~= nil and shown("Game Language") ~= nil, "Settings > General shows 'Language', on Game Language")
	check(shown("Reload to change the language") == nil, "nothing asks for a reload before a choice")
	check(Lo:Choose("xxXX") == false and BagSmithDB.language == nil, "a language there isn't can't be chosen")
	check(Lo:Choose("ruRU") and BagSmithDB.language == "ruRU" and Lo:Current() == "enUS" and Lo:NeedsReload() and not Lo:Unread(), "chosen: saved for the account, in use after a reload")
	P:Refresh(); settle(M)
	check(shown("Reload to change the language") ~= nil and shown("Reload Interface") ~= nil, "Settings says so, with a button to reload")
	check(Lo:Choose("") and BagSmithDB.language == nil and not Lo:NeedsReload(), "back to Game Language: nothing saved, no reload needed")
	P:Refresh(); settle(M)
	check(shown("Reload to change the language") == nil, "and the note goes")
	check(P.NEW.release == "2.8" and P.NEW.keys.language == "general", "'Language' wears 2.8's NEW tag")
	-- the card comes first on the page, and the rest of the page is what it is without it (the older sets hold it to its words)
	local function drawnRows()
		local rows = {}
		local was = {}
		for _, kind in ipairs({ "Card", "Text", "Caption", "Row", "Check", "Dropdown", "More", "Button", "MiniNote" }) do
			local real = P[kind]; was[kind] = rawget(P, kind)
			P[kind] = function(self, a, ...) rows[#rows + 1] = kind .. ":" .. tostring(a); return real(self, a, ...) end
		end
		P:Refresh(); settle(M)
		for kind, f in pairs(was) do P[kind] = f end
		return rows
	end
	local with = drawnRows()
	local choices = Lo.Choices; Lo.Choices = function() return {} end
	local without = drawnRows(); Lo.Choices = choices
	check(with[1] == without[1] and with[2] == "Card:Language" and with[3] == "Dropdown:language" and with[4] == "Card:Opening BagSmith", "the Language card is the page's first (" .. table.concat(with, " | ", 1, 4) .. ")")
	table.remove(with, 2); table.remove(with, 2)
	check(#without > 5 and table.concat(with, "|") == table.concat(without, "|"), "and changes nothing else on it")
	n = boot({ version = "2.8.0-beta1" })
	local c = n.Locale:Choices()
	check(#c == 3 and c[3][1] == "test", "a beta offers the Test Language")
	n = boot({ version = "2.8.0", db = { language = "test" } })
	check(#n.Locale:Choices() == 0 and n.L["Mark as Junk"] == "Mark as Junk" and n.Locale:Current() == "enUS", "a release doesn't, and one left on it goes back to English")
end
do   -- a client that reads the saved settings late
	local n = boot({ langs = russian(), db = { language = "ruRU" }, before = function(M)
		local db = _G.BagSmithDB; _G.BagSmithDB = nil
		local fire = M.fire
		M.fire = function(e, a, ...) if e == "ADDON_LOADED" and a == "BagSmith" and not _G.BagSmithDB then _G.BagSmithDB = db end return fire(e, a, ...) end
	end })
	check(n.Locale:Current() == "enUS" and n.Locale:Unread() and n.Locale:Line():find("could not be read in time", 1, true) ~= nil, "a choice the game gave too late is told by /bs check")
end

------------------------------------------------------------------------
-- In use: nothing translated is saved, compared or searched wrongly
------------------------------------------------------------------------
do
	local n, M = boot({ game = "ruRU", langs = russian() })
	n.Window:Show(); settle(M, 6)
	local byID = {}
	for _, r in ipairs(n.items or {}) do byID[r.itemID] = r end
	check(byID[2589] and byID[2589].laneId ~= "Материалы", "an item's section is kept by its ID, not its name")
	for _, id in ipairs(n.db.laneOrder or {}) do check(not tostring(id):find("[\208\209]"), "the section order holds IDs: " .. tostring(id)) end
	for _, id in ipairs({ "TradeGoods", "Gear", "Junk", "Consumables" }) do check(n.CAT_LABEL[id] ~= nil, "the section " .. id .. " has a name to show") end
	check(n.Sections:Label("Gear") == "Снаряжение", "and shows it translated")
	local P = n.SettingsPanel
	P:Show(); P:ShowPage("general"); settle(M)
	check(P.page == "general", "Settings opens a page by its ID")
	P:SetQuery("подсказки"); settle(M)
	local function drawn(text)
		for _, f in ipairs(M.frames) do if f:IsShown() then for _, r in ipairs(f.regions or {}) do if type(r.text) == "string" and r.text:find(text, 1, true) and r.shown ~= false then return true end end end end
		return false
	end
	check(drawn("Подсказки") and not drawn("Opening BagSmith"), "Settings can be searched in Russian, whatever the capitals")
	P:SetQuery("tooltips"); settle(M)
	check(drawn("Подсказки"), "and still in English")
	P:SetQuery(""); settle(M)
	local function saved(t, path, seen)
		seen = seen or {}; if seen[t] then return end; seen[t] = true
		for k, v in pairs(t) do
			local at = path .. "." .. tostring(k)
			if type(k) == "string" and k:find("[\208\209]") then check(false, "translated text in the saved settings: " .. at) end
			if type(v) == "string" and v:find("[\208\209]") then check(false, "translated text in the saved settings: " .. at .. " = " .. v) end
			if type(v) == "table" then saved(v, at, seen) end
		end
	end
	saved(BagSmithDB, "BagSmithDB"); saved(BagSmithCharDB, "BagSmithCharDB")
	check(true, "nothing translated was saved")
end

------------------------------------------------------------------------
-- The letters of another alphabet: font families
------------------------------------------------------------------------
do
	local made, keep = {}, { CreateFont = _G.CreateFont }
	local TEMPLATES = { "GameFontHighlightSmall", "GameFontHighlight", "GameFontNormal", "GameFontNormalSmall", "GameFontNormalLarge", "GameFontHighlightLarge", "GameFontNormalHuge" }
	for _, t in ipairs(TEMPLATES) do keep[t] = _G[t] end
	local function plainFont(name, path, size, flags)
		local f = { name = name, font = { path, size, flags } }
		function f:SetFont(p, z, g) self.font = { p, z, g }; return true end
		function f:GetFont() return self.font[1], self.font[2], self.font[3] end
		for _, k in ipairs({ "SetTextColor", "SetShadowColor", "SetShadowOffset", "SetJustifyH", "SetJustifyV", "SetSpacing" }) do f[k] = function() end end
		function f:GetTextColor() return 1, 1, 1, 1 end
		function f:GetShadowColor() return 0, 0, 0, 1 end
		function f:GetShadowOffset() return 1, -1 end
		_G[name] = f
		return f
	end
	local function familyOf(name, members)
		local f = plainFont(name)
		f.members = {}
		for _, m in ipairs(members) do f.members[m.alphabet] = plainFont(name .. "_" .. m.alphabet, m.file, m.height, m.flags) end
		f.GetFontObjectForAlphabet = function(s, a) return s.members[a] end
		f.GetFont = function(s) return s.members.roman:GetFont() end
		f.SetFont = function() error("a family's face is set alphabet by alphabet") end
		return f
	end
	-- the game's fonts as Forever has them: families of its own, Chinese drawn larger; canMake: CreateFontFamily is there
	local function gameFonts(canMake)
		return function()
			for name in pairs(_G) do if type(name) == "string" and name:find("^BagSmith%a*Font_") then _G[name] = nil end end
			made = {}
			_G.CreateFont = function(name) return plainFont(name) end
			for _, t in ipairs(TEMPLATES) do
				familyOf(t, { { alphabet = "roman", file = "Fonts\\FRIZQT__.TTF", height = 10, flags = "" }, { alphabet = "russian", file = "Fonts\\FRIZQT___CYR.TTF", height = 10, flags = "" },
					{ alphabet = "korean", file = "Fonts\\2002.TTF", height = 10, flags = "" }, { alphabet = "simplifiedchinese", file = "Fonts\\ARKai_T.ttf", height = 13, flags = "" },
					{ alphabet = "traditionalchinese", file = "Fonts\\blei00d.TTF", height = 13, flags = "" } })
			end
			_G.CreateFontFamily = canMake and function(name, members) made[name] = familyOf(name, members); return made[name] end or nil
		end
	end
	local function profile(more) local p = { skin = "modern", view = "list", grp = "type" }; for k, v in pairs(more or {}) do p[k] = v end; return { Default = p } end
	local n, M = boot({ langs = russian(), db = { language = "ruRU", profiles = profile({ fontName = "Roboto Condensed", fontScale = 1.2 }) }, before = gameFonts(true) })
	n.Window:Show(); settle(M)
	check(n.Locale:OtherAlphabet() == "russian" and n.Fonts:Families(), "Russian in an English game: the fonts are families")
	local item = made.BagSmithFont_GameFontHighlightSmall
	check(item ~= nil, "BagSmith's own fonts are made as families")
	if item then
		local ru, size = item.members.russian:GetFont()
		check(ru == "Fonts\\FRIZQT___CYR.TTF" and size == math.max(6, math.floor(10 * n.Fonts:Scale() + 0.5)), "Russian letters come from the game's Russian file, at the chosen Text Size (" .. tostring(ru) .. ", " .. tostring(size) .. ")")
		check(tostring((item.members.roman:GetFont())):find("Roboto", 1, true) ~= nil, "and the chosen Font still draws the rest (" .. tostring((item.members.roman:GetFont())) .. ")")
	end
	check(n.Fonts:Face() == nil, "a text that would take one file keeps its family")
	local en = n.Fonts:RowNeed()
	n = boot({ langs = function(ns) local L = ns.Language("zhCN", "简体中文", { english = "Simplified Chinese" }); if L then L["Junk"] = "垃圾" end end, db = { language = "zhCN", profiles = profile({ fontScale = 1.2 }) }, before = gameFonts(true) })
	check(n.Fonts:RowNeed() > en, "Chinese letters are drawn larger, so rows make room for them")
	n = boot({ langs = russian(), before = gameFonts(true) })
	n.Window:Show()
	check(not n.Fonts:Families() and next(made) == nil and _G.BagSmithFont_GameFontHighlightSmall ~= nil, "English: no families, the fonts as before")
	n = boot({ game = "ruRU", langs = russian(), before = gameFonts(true) })
	check(not n.Fonts:Families() and next(made) == nil, "a Russian game has its own letters: no families")
	n = boot({ langs = russian(), db = { language = "ruRU" }, before = gameFonts(false) })
	check(not n.Fonts:Families() and n.Locale:Current() == "ruRU", "a client without CreateFontFamily: plain fonts, no error")
	for k in pairs(keep) do _G[k] = keep[k] end
	for _, t in ipairs(TEMPLATES) do _G[t] = keep[t] end
	_G.CreateFontFamily = nil
end

------------------------------------------------------------------------
-- The language files BagSmith comes with
------------------------------------------------------------------------
-- (2.8.0-beta2) One for every language the game comes in, ready to be written in. Until it has a line, nobody sees it.
do
	local toc, codes = readAll("BagSmith/BagSmith.toc"), {}
	for code in toc:gmatch("\nLocales\\(%l%l%u%u)%.lua") do codes[#codes + 1] = code end
	check(table.concat(codes, " "):find("deDE esES esMX frFR koKR ptBR ruRU zhCN zhTW", 1, true) ~= nil, "a file for every language the game comes in (" .. table.concat(codes, " ") .. ")")
	local function listed(n, code) for _, c in ipairs(n.Locale:Choices()) do if c[1] == code then return c[2] end end end
	local function first(only)   -- the files (or that one) with a first line filled in
		return function(c, src)
			if only and c ~= only then return end
			local out, k = src:gsub('(L%["Backpack"%] = )""', '%1"Xyz"', 1)
			return k == 1 and out or nil
		end
	end
	-- a translator's first line, in an English game: in the list, not in use until it's picked
	local started = boot({ shipped = true, write = first() })
	local onlyKorean = boot({ shipped = true, write = first("koKR") })
	check(#onlyKorean.Locale.list == 1 and listed(onlyKorean, "koKR") ~= nil, "one language started: it's the only one in the list")
	for _, code in ipairs(codes) do
		local src = readAll("BagSmith/Locales/" .. code .. ".lua")
		local blank = not src:gsub('""', ""):find('\nL%[[^\n]-"%] = [^\n]*"')
		local n = boot({ game = code, shipped = true, version = "2.8.0" })
		check((n.errors or 0) == 0 and #n.LoadCheck:Missing() == 0, code .. ": its file is read, in a game in that language")
		check((listed(n, code) == nil) == blank, code .. ": in the list only with something in it")
		local lang = n.Locale.byCode[code]
		check((n.Locale:Current() == code) == (lang ~= nil and not lang.draft), code .. ": and used by itself only if it isn't a draft")
		for key, v in pairs(n.Locale.words) do
			if type(v) == "table" then check(#v == ((code == "ruRU" and 3) or (code:find("^zh") and 1) or (code == "koKR" and 1) or 2), code .. ": the forms of " .. key) end
		end
		if blank then
			check(src:find("TRANSLATING.md", 1, true) ~= nil and src:find("draft = true", 1, true) ~= nil, code .. ": the file says where the guide is, and starts as a draft")
			check(listed(started, code) ~= nil and listed(started, code):find("draft", 1, true) and started.L["Backpack"] == "Backpack", code .. ": with one line filled in, it's in the list as a draft")
			n = boot({ shipped = true, write = first(code), db = { language = code } })
			check(n.Locale:Current() == code and n.L["Backpack"] == "Xyz" and n.L["Search"] == "Search", code .. ": picked, that line is translated and the rest in English")
		end
	end
	local n = boot({ shipped = true, game = "deDE", write = first("deDE") })
	check(listed(n, "deDE") ~= nil and n.L["Backpack"] == "Backpack", "a draft isn't used by itself in a game in its language either")
	-- nobody has started one: a release has no choice to offer, and no Language card
	n = boot({ langs = function(ns) ns.Language("deDE", "Deutsch", { english = "German", draft = true })["Backpack"] = "" end })
	check(#n.Locale:Choices() == 0, "files with nothing in them: a release offers no choice")
	n = boot({ langs = function(ns) local L = ns.Language("ruRU", "Русский", RU); check(L == nil, "a finished language that isn't in use: its file stops at the top") end })
	-- picked while there was something in it, and empty now (an update put its own file there)
	n = boot({ db = { language = "deDE" }, langs = function(ns) ns.Language("deDE", "Deutsch", { english = "German", draft = true })["Backpack"] = "" end })
	check(listed(n, "deDE") ~= nil and n.Locale:Current() == "enUS" and n.L["Backpack"] == "Backpack", "the one picked stays in the list, in English while it's empty")
	-- a blank or half filled count isn't a line yet
	n = boot({ langs = function(ns) local L = ns.Language("ruRU", "Русский", { english = "Russian", draft = true }); L["%d items"] = { "", "", "" }; L["%d stacks"] = { "a", "", "c" }; L["Search"] = "" end })
	check(#n.Locale.list == 0, "counted lines left empty don't count as started")

	-- a quote too few: the whole file is unread. BagSmith works, in English, and says which file
	local said = {}
	n = boot({ shipped = true, db = { language = "frFR" }, before = function(M)
		local add = DEFAULT_CHAT_FRAME.AddMessage
		DEFAULT_CHAT_FRAME.AddMessage = function(self, t, ...) said[#said + 1] = tostring(t); if add then return add(self, t, ...) end end
	end, write = function(c) if c == "frFR" then return "-- (a file the game couldn't read)" end end })
	local LC = n.LoadCheck
	if not LC.ran then LC:Run() end
	check(table.concat(LC:Missing(), " ") == "Locales/frFR.lua" and not LC:Incomplete(), "a language file with a mistake in it: BagSmith isn't incomplete for that")
	local lines = 0
	for _, t in ipairs(said) do if t:find("couldn't read its language file Locales/frFR.lua", 1, true) then lines = lines + 1 end end
	check(lines == 1 and not (LC.frame and LC.frame:IsShown()), "one line in chat names the file, and no window opens (" .. lines .. ")")
	for _, t in ipairs(said) do check(not t:find("was updated while the game was running", 1, true), "nothing about an update") end
end

------------------------------------------------------------------------
-- The version and the changelog
------------------------------------------------------------------------
do
	local ver = readAll("BagSmith/BagSmith.toc"):match("\n## Version: ([^\n]+)\n") or ""
	local major, minor = ver:match("^(%d+)%.(%d+)")
	check(major and (tonumber(major) > 2 or tonumber(minor) >= 8), "the TOC's version is 2.8's, or later: " .. ver)
	local log = "\n" .. readAll("BagSmith/CHANGELOG.md")
	local top = log:match("\n## 2%.8%.0[^\n]*\n(.-)\n## ") or ""
	check(top:find("'Language'", 1, true) ~= nil and top:find("TRANSLATING.md", 1, true) ~= nil, "the changelog tells of the setting, and of the guide for translators")
	check(not top:find("\226\128\147", 1, true) and not top:find("\226\128\148", 1, true), "without a dash")
end
