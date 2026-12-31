-- ======== 2.0.0-beta17 (Shweep, 1 Dec) ========
-- What FlareUI 7.2's notes teach, asked by him ("anything we can learn from what they learned?"): "Restart the game
-- fully after updating, not just /reload: this update adds a file". A game that was running when an update arrived
-- reads none of the files the update added. 2.0 adds four over 1.12.3, and without them it loads with no error and
-- no Quick Setup, no icon tabs, no bag sorting menus. So BagSmith says so: a line in chat and, his ask, "why not a
-- popup message w/ a confirm/close button?", a small window with one button. Its wording is his ("popup wording is
-- good"). And the release notes open with a Heads up list ("the idea is a good idea to add to our 2.0 notes and
-- anytime it matters in future"; "don't need: \"and BagSmith tells you if part of it has not loaded.\" / otherwise
-- that is fine, maybe italicize the heads up portion?").
--
--   1. The list of added files, their marks and the TOC agree.
--   2. All files read: nothing is said, nothing is shown.
--   3. A file not read: the line, the window, its button, Escape.
--   4. A fight, a second loading screen, /bs, What's New.
--   5. The check needs no other file, and a client that lacks a piece.
--   6. The changelog's Heads up, the restart entry, the version.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end

-- The TOC's files as 1.12.3 had them: what a game that was running before the update can read after a /reload.
-- A file that is in the TOC and not in this list is one an update added, and must be in LoadCheck.FILES.
local BASE = {}
for file in ([[Libs/LibStub/LibStub.lua Libs/CallbackHandler-1.0/CallbackHandler-1.0.lua
	Libs/LibSharedMedia-3.0/LibSharedMedia-3.0.lua Libs/LibDataBroker-1.1/LibDataBroker-1.1.lua Libs/LibDBIcon-1.0/LibDBIcon-1.0.lua
	Core/Init.lua Core/Settings.lua Core/API.lua Core/Columns.lua Core/Classify.lua Core/Rules.lua Core/ItemTree.lua Core/Sections.lua
	Core/GearSets.lua Core/Scanner.lua Core/Inventory.lua Core/Currency.lua Core/AH.lua Core/Skins.lua Core/Fonts.lua Core/Why.lua
	Core/Junk.lua Core/Marks.lua Core/Pawn.lua Core/Share.lua Core/KeyBinds.lua Core/MakeRoom.lua Core/Prompts.lua Core/Disenchant.lua
	Core/Usability.lua Core/Buttons.lua Core/Corners.lua Frames/Outline.lua Frames/View.lua Frames/CompactCategories.lua
	Frames/ViewList.lua Frames/Scroll.lua Frames/Classic.lua Frames/Window.lua Frames/Drop.lua Frames/Popups.lua Frames/SectionsUI.lua
	Frames/RuleList.lua Frames/SectionEditor.lua Frames/Drawer.lua Frames/SettingsPanel.lua Frames/Options.lua Frames/Minimap.lua
	Frames/Bank.lua Frames/BagBar.lua Frames/WhatsNew.lua Core/Hooks.lua Core/Tutorials.lua Core/SwapHint.lua Core/Slash.lua]]):gmatch("%S+") do
	BASE[file] = true
end
local TEXT = "BagSmith was updated while the game was running, so part of it hasn't loaded. Exit the game fully and start it again."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 2 #9)
local ADDED = { "Core/BagSorting.lua", "Core/TabIcons.lua", "Frames/IconPicker.lua", "Frames/QuickSetup.lua", "Core/Controller.lua", "Frames/BindBar.lua", "Core/Locale.lua" }   -- (by design since 2.5.0-beta1: and the controller support)   -- (by design since 2.7.0-beta1: and Bind to Action Bar's chooser)

local function tocFiles()
	local out = {}
	for line in io.lines("BagSmith/BagSmith.toc") do
		if line:match("%.lua%s*$") and not line:match("^#") then
			local rel = line:gsub("\\", "/"):gsub("%s+$", "")
			out[#out + 1] = rel
		end
	end
	return out
end

-- The addon as the game loads it: an error in one file ends that file and the next still loads; a file in o.skip is
-- not read at all (the game does not know it yet); o.only, when given, says which files exist.
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", tabStyle = "text", tabPosition = "bottom" } }, whatsNewSeen = o.seen or "2.0.0" }
	_G.BagSmithWhatsNew = nil
	_G.BagSmithLoadNotice, _G.BagSmithLoadNoticeEscape = nil, nil   -- (a named frame outlives the mock that made it)
	if o.client then o.client(M) end
	local n, errs = {}, {}
	M.addon = n
	if o.before then o.before(n) end
	for _, rel in ipairs(tocFiles()) do
		if not (o.skip and o.skip[rel]) and not (o.only and not o.only[rel]) then
			local chunk = assert(loadfile("BagSmith/" .. rel))
			local ok, err = pcall(chunk, "BagSmith", n)
			if not ok then errs[#errs + 1] = rel .. ": " .. tostring(err) end
		end
	end
	if n.QuickSetup then n.QuickSetup.asked = true end
	if n.DEFAULTS then n.DEFAULTS.tabStyle, n.DEFAULTS.tabPosition = "text", "bottom" end
	n.version = o.version or "2.0.0-beta17"
	if o.fight then M.combat = true end
	if not o.noLogin then
		M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
		if not o.noTimers then M.runTimers(); M.runTimers() end
	end
	return n, M, errs
end
local function said(M) local c = 0; for _, l in ipairs(M.log) do if tostring(l):find(TEXT, 1, true) then c = c + 1 end end return c end
local function notice() return _G.BagSmithLoadNotice end
local function shown() local f = notice(); return f ~= nil and f:IsShown() and true or false end
local function set(list) local s = {}; for _, v in ipairs(list) do s[v] = true end return s end

------------------------------------------------------------------------
-- 1. The list of added files, their marks and the TOC agree
------------------------------------------------------------------------
do
	local n = boot()
	local LC = n.LoadCheck
	check(type(LC) == "table" and type(LC.FILES) == "table", "the load check is there, with its list of files")
	local files = tocFiles()
	local inToc, listed = set(files), set(LC.FILES)
	-- (by design since 2.8.0-beta1: Core/Locale.lua, and after it a language's file each, put there by tools/locales.py)
	local own = {}
	for _, rel in ipairs(LC.FILES) do if not rel:find("^Locales/%l%l%u%u%.lua$") then own[#own + 1] = rel end end
	check(#own == #ADDED and table.concat(own, " ") == table.concat(ADDED, " "), "the files added since 1.12.3 (four in 2.0, one in 2.5, one in 2.7, one in 2.8), and the languages' (" .. table.concat(LC.FILES, " ") .. ")")
	local unlisted, stale, twice, seen = {}, {}, {}, {}
	for _, rel in ipairs(files) do
		if not BASE[rel] and not listed[rel] then unlisted[#unlisted + 1] = rel end
	end
	for _, rel in ipairs(LC.FILES) do
		if not inToc[rel] or BASE[rel] then stale[#stale + 1] = rel end
		if seen[rel] then twice[#twice + 1] = rel end
		seen[rel] = true
	end
	check(#unlisted == 0, "every file the TOC has and 1.12.3 did not is in LoadCheck.FILES: a new file goes in the list and marks itself (" .. table.concat(unlisted, " ") .. ")")
	check(#stale == 0 and #twice == 0, "the list names only files the TOC has and 1.12.3 did not, each once (" .. table.concat(stale, " ") .. table.concat(twice, " ") .. ")")
	-- each listed file says it was read, with its own name, before anything else it does; no file says another's
	local late, wrong, none = {}, {}, {}
	for _, rel in ipairs(files) do
		if rel:find("^Core/") or rel:find("^Frames/") or rel:find("^Locales/") then
			local src = slurp("BagSmith/" .. rel)
			local marks = {}
			for name in src:gmatch('ns%.filesRead%["([^"]+)"%] = true') do marks[#marks + 1] = name end
			if listed[rel] then
				if #marks ~= 1 then none[#none + 1] = rel
				elseif marks[1] ~= rel then wrong[#wrong + 1] = rel
				else
					local head = src:sub(1, (src:find('ns.filesRead["' .. rel .. '"] = true', 1, true)) - 1)
					-- before the mark: comments, blank lines, the line that takes the addon's name and table, and the table's making
					local code = head:gsub("%-%-%[%[.-%]%]", ""):gsub("%-%-[^\n]*", ""):gsub("local [%w_]+, ns = %.%.%.", ""):gsub("ns%.filesRead = ns%.filesRead or {};", ""):gsub("%s+", "")
					if code ~= "" then late[#late + 1] = rel end
				end
			elseif #marks > 0 and rel ~= "Core/Init.lua" then wrong[#wrong + 1] = rel end
		end
	end
	check(#none == 0, "each listed file marks itself exactly once (" .. table.concat(none, " ") .. ")")
	check(#wrong == 0, "each mark names its own file, and no other file carries one (" .. table.concat(wrong, " ") .. ")")
	check(#late == 0, "the mark is the first thing a listed file does (" .. table.concat(late, " ") .. ")")
	check(n.filesRead and n.filesRead["Core/BagSorting.lua"] and n.filesRead["Core/TabIcons.lua"] and n.filesRead["Frames/IconPicker.lua"] and n.filesRead["Frames/QuickSetup.lua"], "loaded whole, all four are marked read")
	check(LC.TEXT == TEXT and LC.BUTTON == "Okay", "the wording as he approved it, and the button's")
	check(not LC.TEXT:find("\226\128\148", 1, true) and not LC.TEXT:find("\226\128\147", 1, true), "no dashes in it")
end

------------------------------------------------------------------------
-- 2. All files read: nothing is said, nothing is shown
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, errs = boot({ skin = skin, seen = "1.12.3" })
	local LC = n.LoadCheck
	check(#errs == 0, skin .. ": every file loads")
	check(#LC:Missing() == 0 and LC:Incomplete() == false, skin .. ": nothing is missing")
	check(LC.ran == true, skin .. ": the check has run by now")
	check(said(M) == 0 and notice() == nil, skin .. ": no line in chat, and the window is never built")
	SlashCmdList.BAGSMITH("check")
	local line
	for _, l in ipairs(M.log) do if tostring(l):find("Files not read:", 1, true) then line = l end end
	check(said(M) == 0 and line ~= nil and line:find("Files not read: none", 1, true) ~= nil, skin .. ": /bs check says no file is unread, and no command says the line")
	-- What's New opens as it always has, with the bags
	n.Window:Show(); M.runTimers()
	check(_G.BagSmithWhatsNew ~= nil and _G.BagSmithWhatsNew:IsShown(), skin .. ": What's New opens with the bags for someone who has not seen 2.0")
end

------------------------------------------------------------------------
-- 3. A file not read: the line, the window, its button, Escape
------------------------------------------------------------------------
-- each of the four by itself, then all four: the update from 1.12.3 as a player gets it
local CASES = {}
for _, f in ipairs(ADDED) do CASES[#CASES + 1] = { f } end
CASES[#CASES + 1] = ADDED
for _, case in ipairs(CASES) do
	local tag = (#case == 1 and case[1] or "all four") .. " not read: "
	local backdrop, delay
	local n, M, errs = boot({ skip = set(case), noTimers = true, client = function(M)
		local after = C_Timer.After
		C_Timer.After = function(secs, fn) delay = delay or {}; delay[#delay + 1] = secs; return after(secs, fn) end
		local create = _G.CreateFrame
		_G.CreateFrame = function(kind, name, parent, template)
			local f = create(kind, name, parent, template)
			if name == "BagSmithLoadNotice" then f.template = template; f.SetBackdrop = function(_, b) backdrop = b end end
			return f
		end
	end })
	local LC = n.LoadCheck
	check(#errs == 0, tag .. "no file stops on an error (" .. tostring(errs[1]) .. ")")
	check(table.concat(LC:Missing(), " ") == table.concat(case, " ") and LC:Incomplete() == true, tag .. "Missing names what was not read, in the list's order")
	-- not before its moment
	check(said(M) == 0 and notice() == nil and LC.ran == nil, tag .. "nothing yet at the loading screen's end")
	local mine = false
	for _, secs in ipairs(delay or {}) do if secs == LC.DELAY then mine = true end end
	check(LC.DELAY == 1 and mine, tag .. "the check waits a second")
	M.runTimers(); M.runTimers()
	check(n.ready == true, tag .. "BagSmith still starts")
	check(said(M) == 1, tag .. "the line is said in chat, once")
	local mineLine
	for _, l in ipairs(M.log) do if tostring(l):find(TEXT, 1, true) then mineLine = tostring(l) end end
	check(mineLine == "|cfffac775BagSmith|r " .. TEXT, tag .. "as BagSmith's own line, the words whole")
	local f = notice()
	check(f ~= nil and f:IsShown() and LC.frame == f, tag .. "the window shows")
	if f then
		check(f.strata == "DIALOG" and f.toplevel == true and f.parent == UIParent, tag .. "over the game's windows, on the screen itself")
		check(f.template == "BackdropTemplate" and type(backdrop) == "table" and backdrop.bgFile == "Interface\\DialogFrame\\UI-DialogBox-Background" and backdrop.edgeFile == "Interface\\DialogFrame\\UI-DialogBox-Border", tag .. "in the game's plain dialog art")
		check(f.title and f.title.text == "BagSmith" and f.text and f.text.text == TEXT, tag .. "titled BagSmith, with the words")
		check(f.text.width == LC.WIDTH - 56 and f.text.justifyH == "CENTER", tag .. "the words wrap inside it, centered")
		check(f.ok and f.ok.text == "Okay" and f.ok.parent == f, tag .. "one button, Okay")
		check(f.w == LC.WIDTH and f.h == 22 + f.title:GetStringHeight() + 10 + f.text:GetStringHeight() + 16 + 24 + 20, tag .. "as tall as its words need")
		local p = f.points[1]
		check(#f.points == 1 and p[1] == "CENTER" and p[2] == UIParent and p[5] == 80, tag .. "a little above the middle of the screen")
		-- the button closes it
		f.ok.scripts.OnClick(f.ok, "LeftButton")
		check(not shown(), tag .. "Okay closes it")
		check(said(M) == 1, tag .. "and says nothing more")
	end
	-- the bags still open
	local ok = pcall(function() n.Window:Show(); M.runTimers() end)
	check(ok and n.Window.main.frame:IsShown(), tag .. "the bags still open")
end
-- Escape closes it as it closes any BagSmith window, and it can be shown again (the next /reload does)
do
	local n, M = boot({ skip = set(ADDED) })
	local LC, f = n.LoadCheck, notice()
	local proxy = _G.BagSmithLoadNoticeEscape
	local onList = false
	for _, name in ipairs(UISpecialFrames) do if name == "BagSmithLoadNoticeEscape" then onList = true end end
	check(shown() and proxy ~= nil and proxy:IsShown() and onList, "the window is on the game's Escape list while it shows")
	proxy:Hide()   -- what the game does on Escape
	check(not shown(), "Escape closes it")
	LC:Show()
	check(shown() and notice() == f, "shown again, it is the same window, not a second one")
	check(f.scripts.OnKeyDown == nil and f.scripts.OnGamePadButtonDown == nil, "it takes no key and no controller button")
end

------------------------------------------------------------------------
-- 4. A fight, a second loading screen, /bs, What's New
------------------------------------------------------------------------
do
	-- in a fight the line is said and the window waits for the fight's end
	local n, M = boot({ skip = set(ADDED), fight = true })
	check(said(M) == 1 and not shown(), "in a fight: the line is said, the window waits")
	M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); M.runTimers()
	check(shown() and said(M) == 1, "the fight over: the window shows, and the line is not said twice")
	-- closed, it stays closed through the next loading screens (a zone, an instance) and the next fights
	notice().ok.scripts.OnClick(notice().ok, "LeftButton")
	M.fire("PLAYER_ENTERING_WORLD", false, false); M.runTimers(); M.runTimers()
	M.combat = true; M.fire("PLAYER_REGEN_DISABLED"); M.combat = false; M.fire("PLAYER_REGEN_ENABLED"); M.runTimers()
	check(not shown() and said(M) == 1, "closed, it stays closed for the session: once a login")
end
do
	-- any /bs command says the line again, then does what was asked
	local n, M = boot({ skip = set(ADDED) })
	check(said(M) == 1, "(the line at login)")
	local was = n.Window.main.frame:IsShown()
	SlashCmdList.BAGSMITH("")
	check(said(M) == 2 and n.Window.main.frame:IsShown() ~= was, "/bs says the line again and still opens the bags")
	SlashCmdList.BAGSMITH("check")
	local line
	for _, l in ipairs(M.log) do if tostring(l):find("Files not read:", 1, true) then line = l end end
	check(said(M) == 3 and line ~= nil and line:find("Files not read: Core/BagSorting.lua, Core/TabIcons.lua, Frames/IconPicker.lua, Frames/QuickSetup.lua", 1, true) ~= nil, "/bs check names the files")
end
do
	-- What's New waits: its card would show what is not there yet, and count as seen
	local n, M = boot({ skip = set(ADDED), seen = "1.12.3" })
	local WN = n.WhatsNew
	check(WN:Pending() == true, "(someone who has not seen 2.0)")
	n.Window:Show(); M.runTimers()
	check(_G.BagSmithWhatsNew == nil or not _G.BagSmithWhatsNew:IsShown(), "What's New does not open by itself while part of BagSmith is unread")
	check(BagSmithDB.whatsNewSeen == "1.12.3" and WN:Pending() == true, "and 2.0 is not counted as seen: the card comes after the restart")
	-- asked for, it still opens
	SlashCmdList.BAGSMITH("new")
	check(_G.BagSmithWhatsNew ~= nil and _G.BagSmithWhatsNew:IsShown(), "/bs new still opens it")
end

------------------------------------------------------------------------
-- 5. The check needs no other file, and a client that lacks a piece
------------------------------------------------------------------------
do
	-- the libraries and the first file alone: whatever else was not read, the notice still comes
	local only = { ["Core/Init.lua"] = true }
	for rel in pairs(BASE) do if rel:find("^Libs/") then only[rel] = true end end
	local n, M, errs = boot({ only = only })
	check(#errs == 0 and n.Skins == nil and n.Popups == nil and n.SettingsPanel == nil, "(only the first of BagSmith's files is loaded)")
	check(said(M) == 1 and shown() and notice().ok.text == "Okay", "the first file alone says the line and shows the window")
	check((n.errors or 0) == 0, "with no error")
end
do
	-- a client with no red button template: a plain button, still Okay
	local n, M = boot({ skip = set(ADDED), client = function(M)
		local create = _G.CreateFrame
		_G.CreateFrame = function(kind, name, parent, template)
			if template == "UIPanelButtonTemplate" and parent and parent.GetName and parent:GetName() == "BagSmithLoadNotice" then error("Couldn't find inherited node: UIPanelButtonTemplate") end
			local f = create(kind, name, parent, template)
			f.SetNormalFontObject = function(self, font) self.normalFont = font end
			return f
		end
	end })
	local f = notice()
	check(shown() and f.ok and f.ok.text == "Okay" and f.ok.normalFont == "GameFontNormal" and (n.errors or 0) == 0, "no button template: a plain button with the game's font, and no error")
	f.ok.scripts.OnClick(f.ok, "LeftButton")
	check(not shown(), "which closes it too")
end
do
	-- a client with no timer: at once
	local n, M = boot({ skip = set(ADDED), noTimers = true, client = function() C_Timer.After = nil end })
	check(said(M) == 1 and shown(), "no timer on this client: the line and the window at the loading screen's end")
end
do
	-- the window cannot be built: the line is still said, the error is kept for /bs errors, nothing else stops
	local n, M = boot({ skip = set(ADDED), client = function(M)
		local create = _G.CreateFrame
		_G.CreateFrame = function(kind, name, parent, template)
			if name == "BagSmithLoadNotice" then error("no such template") end
			return create(kind, name, parent, template)
		end
	end })
	local kept = false
	for _, e in ipairs(n.errorLog or {}) do if tostring(e):find("the restart notice", 1, true) then kept = true end end
	check(said(M) == 1 and not shown() and kept, "a window that cannot be built: the line is said, and the error is kept for /bs errors")
	local ok = pcall(function() n.Window:Show(); M.runTimers() end)
	check(ok and n.Window.main.frame:IsShown(), "and the bags open")
end

do
	-- a mark made before the first file ran is kept (the marks do not depend on the order the files load in)
	local n, M = boot({ skip = set({ "Core/TabIcons.lua", "Frames/IconPicker.lua" }), before = function(n) n.filesRead = { ["Core/TabIcons.lua"] = true } end })
	check(table.concat(n.LoadCheck:Missing(), " ") == "Frames/IconPicker.lua", "a file marked read before the first file ran still counts as read (" .. table.concat(n.LoadCheck:Missing(), " ") .. ")")
end
do
	-- a chat that fails: the window still comes, and the error is kept
	local n, M = boot({ skip = set(ADDED), noTimers = true })
	local add = DEFAULT_CHAT_FRAME.AddMessage
	DEFAULT_CHAT_FRAME.AddMessage = function(_, m) if tostring(m):find(TEXT, 1, true) then error("no chat yet") end return add(_, m) end
	M.runTimers(); M.runTimers()
	DEFAULT_CHAT_FRAME.AddMessage = add
	local kept = false
	for _, e in ipairs(n.errorLog or {}) do if tostring(e):find("the restart line", 1, true) then kept = true end end
	check(shown() and kept, "a chat line that fails: the window still shows, and the error is kept for /bs errors")
end
do
	-- two loading screens before the check's moment (a login straight into an instance): still once
	local n, M = boot({ skip = set(ADDED), noTimers = true })
	M.fire("PLAYER_ENTERING_WORLD", false, false)
	M.runTimers(); M.runTimers()
	check(said(M) == 1 and shown(), "two loading screens before its moment: the line once, the window once")
end

------------------------------------------------------------------------
-- 6. The changelog's Heads up, the restart entry, the version
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local sec = log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4\n") or ""   -- (by design since 2.1.0-beta1: 2.1.0's section is above it now)
	local flat = sec:gsub("\n  ", " ")
	-- (by design since 2.0.0-beta18: a fourth line, that Sections: All is called Combined; and the pinned line names the
	-- switch's new choice and where Full-Width Pinned is now, Shweep: "sounds good")
	local WANT = "\n*Heads up:*\n"
		.. "- *Restart the game fully after updating, not just /reload. 2.0 adds files.*\n"
		.. "- *Sell Junk: if you told the game to have Sell Junk ignore a bag, BagSmith's junk selling now leaves that bag alone too.*\n"
		.. "- *Sections: All is now called Combined, so it isn't mixed up with the All tab.*\n"
		.. "- *With Sections set to Combined and Split View or Compact View, pinned sections now share rows. Turn on Full-Width Pinned in Settings > Sections > Pinned Sections to give each a row of its own again.*\n"
		-- (by design since 2.0.0-beta26: a fifth line, the new look of tabs with names, shown to Shweep)
		.. "- *Tabs with names now look like icon tabs. In the Classic skin, that's the tabs of the Professions window.*\n"
		.. "\nNew:\n"
	check(flat:sub(1, #WANT) == WANT, "the 2.0.0 section opens with the Heads up list, in italics, his three lines as settled, above New")
	check(select(2, flat:gsub("Heads up", "")) == 1 and not flat:find("tells you if part of it has not loaded", 1, true), "once, and without the words he struck")
	-- (by design since 2.0.0-beta24, Shweep's option A on the beta23 re-audit: and automatic junk selling waits for the restart)
	check(flat:find("\n- Restart reminder: if you update BagSmith while the game is running and only reload, part of it can't load yet. BagSmith now tells you to exit the game and start it again, and automatic junk selling waits until you do.\n", 1, true) ~= nil, "New: the restart reminder")
	local body = "\n" .. sec .. "\n"
	local cHeads, cNew, cChanged, cFixed = body:find("\n*Heads up:*\n", 1, true), body:find("\nNew:\n", 1, true), body:find("\nChanged:\n", 1, true), body:find("\nFixed:\n", 1, true)
	local function count(from, to) return select(2, body:sub(from, to):gsub("\n%- ", "")) end
	local nHeads, nNew, nChanged, nFixed = count(cHeads, cNew), count(cNew, cChanged), count(cChanged, cFixed), count(cFixed, #body)
	local long, dash = false, false
	for line in sec:gmatch("[^\n]+") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	-- (by design since 2.0.0-beta18: four heads up, and two more under Changed, the rename and the icon buttons)
	-- (by design since 2.0.0-beta24: one more under Fixed, the pouch's retry, the beta23 re-audit's BS23-03: 32 entries, four fixed; 36 "- " lines)
	-- (by design since 2.0.0-beta26: a fifth Heads up line, the new look of tabs with names, Shweep: "the new tabs we have for icons, I want to use that with names"; 37 "- " lines)
	-- (by design since 2.0.0-beta28: two more under New, Collapsible Tabs and Hide Tabs in Travel Mode, and two more under Changed, greyed choices saying why and Tabs Remember Their Setup: 36 entries, sixteen new, sixteen changed; 41 "- " lines)
	-- (by design since 2.0.0-beta31: three more under New, TradeSkillMaster prices, price sources from other addons (BagSmith.API 1.3) and what plugins can do on Settings > Plugins: 39 entries, nineteen new; 44 "- " lines)
	-- (by design since 2.0.0-beta35, Shweep: "including your optional suggestions": two more under New, Quick Setup's Helpers step and one window at a time)
	check(nHeads == 5 and nNew == 21 and nChanged == 16 and nFixed == 4 and not long and not dash, "five heads up, then twenty-one new, sixteen changed, four fixed: 39 entries; no long line, no dashes (" .. nHeads .. ", " .. nNew .. ", " .. nChanged .. ", " .. nFixed .. ")")
	-- every Heads up line is in italics from its first letter to its last, across a wrapped line too
	local italic = true
	for item in (flat:sub(cHeads or 1, (flat:find("\nNew:\n", 1, true) or 1))):gmatch("\n%- ([^\n]+)") do
		if not (item:sub(1, 1) == "*" and item:sub(-1) == "*" and select(2, item:gsub("%*", "")) == 2) then italic = false end
	end
	check(italic, "each Heads up line is wrapped in one pair of italics marks")
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("## Version: ([^\r\n]+)")
	local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
	final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
	check((beta and beta >= 17) or final, "the TOC is at 2.0.0-beta17 or later (the exact version is pinned in tests/run.lua)")
	-- the files the list names are in the TOC under their own names (a renamed file would never be marked read)
	for _, rel in ipairs(ADDED) do
		check(toc:find(rel:gsub("/", "\\"), 1, true) ~= nil, "the TOC has " .. rel)
	end
end
