-- ======== 1.12.2 (Shweep, 30 Nov: "please fix that"; "yes a quick hotfix would be good to send over that I can
-- publish asap") ========
-- A hotfix on 1.12.1 with one fix: unticking Custom Sections under Settings > Profile > Shared Between Characters.
--
-- The fault, in every release from 1.8.0, where the switch came in, to 1.12.1: the first time a part of a profile is
-- unshared, each of its keys is copied for the character (Own:Apply in Core/Settings.lua). The copy was made with
-- ns.Copy, which takes a table, and Custom Sections had one key that is not a table: sectionNextId, the next section
-- number. So the click raised an error with the parts left half swapped, the choice was saved all the same, and at
-- every later login the same error stopped BagSmith's load just before it says it is ready: nothing that starts then
-- (the window, the scanner, the hooks, the helpers) ever started, on any character using that profile.
--
-- The fix: the section number is not one of the part's keys any more. It stays with the profile, one counter for
-- every character, so two characters' own sections never get the same number (the shared Section Order, hidden and
-- collapsed sections and sheets name a section by its number). And the copy takes a plain value as it is, should a
-- part ever hold one again. This set follows the switch from the click to the next login, a second character,
-- sharing again, a profile already saved in the broken state, and every part of a profile unshared one at a time;
-- then the changelog, the version, and What's New, which this hotfix leaves alone.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function deep(t) if type(t) ~= "table" then return t end local o = {} for k, v in pairs(t) do o[k] = deep(v) end return o end
local function boot(charName, db, cdb)
	package.loaded.mock = nil
	local M = require("mock")
	M.charName = charName
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = cdb or { version = 1, firstSeen = {} }
	_G.BagSmithDB = db
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	local ready = { n = 0 }
	n:OnSignal("ADDON_READY", function() ready.n = ready.n + 1 end)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, ready
end
-- the game writes the saved data after PLAYER_LOGOUT: a deep copy stands in for that
local function logout(M) M.fire("PLAYER_LOGOUT"); return deep(_G.BagSmithDB), deep(_G.BagSmithCharDB) end
local function ownOf(cdb, db) return cdb.own and cdb.own[db.profiles.Default.profileId] end
local function names(list) local t = {}; for _, c in ipairs(list or {}) do t[#t + 1] = c.id .. " " .. c.name end; return table.concat(t, ", ") end
local function fresh()
	return { version = 2, chars = {}, cache = {}, whatsNewSeen = "1.12.1",
		profiles = { Default = { skin = "modern", customSections = { { id = "c1", name = "Herbs" } }, sectionMoves = { [2589] = "c1" }, sectionNextId = 2 } } }
end
local function shareSwitch(n, M, key)
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	P.moreOpen = setmetatable({}, { __index = function() return true end })
	P:ShowPage("profile"); M.runTimers()
	for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == key then return w end end
end

------------------------------------------------------------------------
-- 1. The click, the session after it, the next login
------------------------------------------------------------------------
local n, M, ready = boot("Aldren Thorne", fresh())
check(n.loaded == true and ready.n == 1 and n.db.shareSections == true and n.db.sectionNextId == 2 and names(n.db.customSections) == "c1 Herbs",
	"(setup) a profile with one custom section, shared as it is by default; BagSmith is ready")
local profileSections = n.db.customSections
local box = shareSwitch(n, M, "shareSections")
check(box and box.text.text == "Custom Sections" and box.box:GetChecked() == true, "(setup) Profile > Shared Between Characters has the Custom Sections switch, ticked")
box.box:SetChecked(false); box.box:GetScript("OnClick")(box.box); M.runTimers()
check((n.errors or 0) == 0, "unticking Custom Sections raises no error (it raised: bad argument #1 to 'pairs' (table expected, got number))")
local own = ownOf(n.cdb, BagSmithDB)
check(n.db.shareSections == false and own ~= nil and type(own.customSections) == "table" and type(own.sectionMoves) == "table", "the character has its own copy of the sections and of the moved items")
check(n.db.customSections == own.customSections and n.db.sectionMoves == own.sectionMoves, "and they stand in the profile's table for the session")
check(own.customSections ~= profileSections and names(own.customSections) == "c1 Herbs" and own.sectionMoves[2589] == "c1", "a copy: the same sections and moved items, not the profile's own tables")
local sw = n.OwnParts.swap
check(sw ~= nil and sw.keys.customSections == profileSections and sw.keys.sectionMoves ~= nil, "the swap is on record, with the profile's own values waiting aside")
check(own.sectionNextId == nil and sw.keys.sectionNextId == nil and n.db.sectionNextId == 2, "the next section number is not swapped: it stays the profile's, one counter for every character")
-- the parts after Custom Sections in the list are still applied: a character's own by default
check(sw.keys.pinnedSections ~= nil and n.db.pinnedSections == own.pinnedSections and sw.keys.customCurrencies ~= nil and n.db.customCurrencies == own.customCurrencies and sw.keys.fav ~= nil,
	"the parts after it in the list are swapped too (pinned sections, custom currencies, pinned currencies)")
-- the rest of what follows a change of sharing ran: the page shows the switch as it is now
box = shareSwitch(n, M, "shareSections")
check(box and box.box:GetChecked() == false, "the page redraws with the switch unticked")
-- a section made now is the character's own
local id = n.Sections:Create("Cloth")
check(id == "c2" and names(n.db.customSections) == "c1 Herbs, c2 Cloth" and #profileSections == 1, "a section made now gets the next number and is the character's own; the profile's list is untouched")
local db, cdbA = logout(M)
check(names(db.profiles.Default.customSections) == "c1 Herbs" and db.profiles.Default.sectionMoves[2589] == "c1" and db.profiles.Default.shareSections == false, "saved: the profile's sections and moved items as they were; the choice with the profile")
check(db.profiles.Default.sectionNextId == 3, "saved: the profile's counter has moved past the number he used: " .. tostring(db.profiles.Default.sectionNextId))
check(names(ownOf(cdbA, db).customSections) == "c1 Herbs, c2 Cloth" and ownOf(cdbA, db).sectionNextId == nil, "saved: the character's own two sections, and no counter of his own")
check((n.errors or 0) == 0, "no errors")

-- the next login: BagSmith is ready, with the character's own sections
n, M, ready = boot("Aldren Thorne", deep(db), deep(cdbA))
check(n.loaded == true and ready.n == 1 and (n.errors or 0) == 0, "the next login: BagSmith finishes loading and says it is ready, once, with no error (it never did: loaded " .. tostring(n.loaded) .. ", ready " .. ready.n .. ")")
check(names(n.db.customSections) == "c1 Herbs, c2 Cloth" and n.db.sectionNextId == 3, "with his own sections")
check(n.Sections:Create("Ore") == "c3", "and the next section he makes is c3")
db, cdbA = logout(M)

------------------------------------------------------------------------
-- 2. A second character on the same profile; sharing again
------------------------------------------------------------------------
local n2, M2, ready2 = boot("Brannoc Vale", deep(db))
check(n2.loaded == true and ready2.n == 1 and (n2.errors or 0) == 0 and names(n2.db.customSections) == "c1 Herbs", "another character starts from the profile's sections, not the first one's: " .. names(n2.db.customSections))
check(n2.db.sectionNextId == 4 and n2.Sections:Create("Leather") == "c4", "what he makes is his own, under a number no other character's section has: " .. names(n2.db.customSections))
local db2, cdbB = logout(M2)
check(names(db2.profiles.Default.customSections) == "c1 Herbs" and db2.profiles.Default.sectionNextId == 5 and names(ownOf(cdbB, db2).customSections) == "c1 Herbs, c4 Leather" and ownOf(cdbB, db2).sectionNextId == nil,
	"saved: the profile's sections untouched, its counter moved on, his own copy with his section")
n, M, ready = boot("Aldren Thorne", deep(db2), deep(cdbA))
check(names(n.db.customSections) == "c1 Herbs, c2 Cloth, c3 Ore" and (n.errors or 0) == 0, "the first character logs in to his own three, without the other's: " .. names(n.db.customSections))
check(n.Sections:Create("Gems") == "c5", "and his next section does not take the number the other character's has: " .. names(n.db.customSections))
-- shared again: the profile's; his copy kept; unshared again: his copy back
n:Set("shareSections", true); M.runTimers()
own = ownOf(n.cdb, BagSmithDB)
check(names(n.db.customSections) == "c1 Herbs" and n.db.sectionNextId == 6 and names(own.customSections) == "c1 Herbs, c2 Cloth, c3 Ore, c5 Gems", "shared again: the profile's sections; his copy kept for later; the counter where it was")
check(n.Sections:Create("Shared One") == "c6" and names(n.db.customSections) == "c1 Herbs, c6 Shared One", "a section made while shared is the profile's, under the next number")
n:Set("shareSections", false); M.runTimers()
check(names(n.db.customSections) == "c1 Herbs, c2 Cloth, c3 Ore, c5 Gems" and n.db.sectionNextId == 7 and (n.errors or 0) == 0, "unshared again: his own come back")

------------------------------------------------------------------------
-- 3. A profile already saved in the broken state, as 1.8.0 to 1.12.1 left it
------------------------------------------------------------------------
do
	-- a healthy login first, for the saved data a real character has (the profile's id, his copies of the parts that
	-- are his own by default)
	local n, M = boot("Aldren Thorne", fresh())
	local db, cdb = logout(M)
	local mine = ownOf(cdb, db)
	check(mine ~= nil and mine.customSections == nil and mine.sectionNextId == nil and mine.pinnedSections ~= nil, "(setup) before the click he has no copy of Custom Sections, and has his own pinned sections")
	-- the click as it went then: the choice saved, the sections and the moved items copied, the copy of the number
	-- failing; the profile's table left holding what the last character to log in saw
	db.profiles.Default.shareSections = false
	mine.customSections = { { id = "c1", name = "Herbs" }, { id = "c2", name = "Cloth" } }
	mine.sectionMoves = { [2589] = "c2" }
	mine.pinnedSections = { c2 = true }
	db.profiles.Default.customSections = { { id = "c1", name = "Herbs" }, { id = "c3", name = "Leather" } }
	db.profiles.Default.sectionNextId = 4
	local ready
	n, M, ready = boot("Aldren Thorne", deep(db), deep(cdb))
	check(n.loaded == true and ready.n == 1 and (n.errors or 0) == 0, "a profile saved in that state loads again: ready, once, no error (loaded " .. tostring(n.loaded) .. ", ready " .. ready.n .. ", errors " .. tostring(n.errors) .. ")")
	local own = ownOf(n.cdb, BagSmithDB)
	check(names(n.db.customSections) == "c1 Herbs, c2 Cloth" and n.db.sectionMoves[2589] == "c2" and n.db.pinnedSections.c2 == true, "he sees his own sections, moved items and pins, as they were at the click")
	check(own.sectionNextId == nil and n.db.sectionNextId == 4, "with the profile's counter, which no section of his has passed")
	check(n.Sections:Create("Ore") == "c4" and names(n.db.customSections) == "c1 Herbs, c2 Cloth, c4 Ore", "so the next section he makes takes a number nothing else has")
	local db2, cdb2 = logout(M)
	check(names(db2.profiles.Default.customSections) == "c1 Herbs, c3 Leather" and db2.profiles.Default.sectionNextId == 5 and names(ownOf(cdb2, db2).customSections) == "c1 Herbs, c2 Cloth, c4 Ore",
		"saved: the profile's own sections go back at logout, and his are kept")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Every part of a profile, unshared one at a time; a table is still a copy; a plain value is taken as it is
------------------------------------------------------------------------
do
	local n, M = boot("Aldren Thorne", fresh())
	local plain = {}
	for _, part in ipairs(n.PROFILE_PARTS) do for _, k in ipairs(part.keys) do if type(n.db[k]) ~= "table" then plain[#plain + 1] = k end end end
	check(#n.PROFILE_PARTS == 7 and #plain == 0, "(every key a part holds is a table: the section number is no longer one of them) " .. table.concat(plain, ","))
	for _, part in ipairs(n.PROFILE_PARTS) do n:Set("share" .. part.key, true) end
	M.runTimers()
	check(n.OwnParts.swap == nil, "(setup) everything shared: nothing swapped")
	local bad = {}
	for _, part in ipairs(n.PROFILE_PARTS) do
		local before = {}
		for _, k in ipairs(part.keys) do before[k] = n.db[k] end
		n:Set("share" .. part.key, false); M.runTimers()
		local own, sw = ownOf(n.cdb, BagSmithDB), n.OwnParts.swap
		for _, k in ipairs(part.keys) do
			local was = before[k]
			if not (sw and own and sw.keys[k] == was and n.db[k] == own[k]) then bad[#bad + 1] = part.key .. "." .. k .. " (not swapped)"
			elseif own[k] == was or type(own[k]) ~= "table" then bad[#bad + 1] = part.key .. "." .. k .. " (the profile's own table, not a copy)" end
		end
		if (n.errors or 0) ~= 0 then bad[#bad + 1] = part.key .. " (an error)" end
	end
	check(#bad == 0, "each of the seven parts can be unshared: every key swapped, as a copy of the profile's table (" .. table.concat(bad, "; ") .. ")")
	-- what he changes in a copy does not reach the profile's own value
	table.insert(n.db.favItems, 6948)
	table.insert(n.db.customSections, { id = "c9", name = "Mine" })
	local sw = n.OwnParts.swap
	check(#sw.keys.favItems == 0 and names(sw.keys.customSections) == "c1 Herbs", "a change he makes is to his copy: the profile's own lists are as they were")
	local db = logout(M)
	check(#db.profiles.Default.favItems == 0 and names(db.profiles.Default.customSections) == "c1 Herbs", "and they are what is saved for the profile")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- should a part ever hold a plain value again, the copy takes it as it is: a part made up here, with a number
	-- and a switch beside a table
	local n, M = boot("Aldren Thorne", fresh())
	n.PROFILE_PARTS[#n.PROFILE_PARTS + 1] = { key = "Probe", label = "Probe", keys = { "sectionNextId", "favSection", "laneOrder" } }
	local order = n.db.laneOrder
	n.db.favSection = false
	n.db.shareProbe = false
	local ok, err = pcall(function() n.OwnParts:Apply() end)
	local own, sw = ownOf(n.cdb, BagSmithDB), n.OwnParts.swap
	check(ok and sw ~= nil, "a part with a number and a switch among its keys can be unshared: " .. tostring(err))
	check(own.sectionNextId == 2 and own.favSection == false and n.db.sectionNextId == 2 and n.db.favSection == false, "the number and the switch are taken as they are, an off switch included")
	check(type(own.laneOrder) == "table" and own.laneOrder ~= order and #own.laneOrder == #order and sw.keys.laneOrder == order, "and the table beside them is still a copy")
	n.db.sectionNextId = 9
	n.OwnParts:Restore()
	check(n.db.sectionNextId == 2 and own.sectionNextId == 9 and n.db.laneOrder == order, "put back: the profile's values return, and his own keeps what he changed")
	table.remove(n.PROFILE_PARTS)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The changelog's 1.12.2 section
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	local top = ("\n" .. log):match("\n## 1%.12%.2\n(.-)\n## 1%.12%.1\n")
	-- (by design since 1.12.2 was merged back into the 2.0 line, 30 Nov: there 2.0.0's section leads the file, so what
	-- holds everywhere is that 1.12.2's section stands right above 1.12.1's; it also read log:find("^## 1%.12%.2\n"),
	-- the top of the file, which is pinned in tests/run.lua)
	check(top ~= nil, "the changelog has 1.12.2, right above 1.12.1")
	top = top or ""
	local flat = top:gsub("\n  ", " ")
	check((flat .. "\n"):find("\n- Profile > Shared Between Characters: unticking Custom Sections works now. It raised an error, and after that BagSmith failed to load on every character using that profile. If that happened to you, BagSmith loads again with this update, with your sections as you left them.\n", 1, true),
		"Fixed: unticking Custom Sections, and what it means for someone it happened to")
	local entries, long, dash = 0, false, false
	for _ in ("\n" .. top):gmatch("\n%- ") do entries = entries + 1 end
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 120 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(entries == 1 and top:find("^\nFixed:\n") and not top:find("\nNew:\n") and not top:find("\nChanged:\n"), "one entry, under Fixed; nothing new or changed")
	check(not long and not dash, "no line over 120 characters, no em or en dashes")
	check(not log:find("## 1%.12%.2%-beta") and not log:find("## 1%.12%.2%-rc"), "one 1.12.2 section, no beta entries")
	-- 1.12.1's section is as it shipped: three entries
	local prev = ("\n" .. log):match("\n## 1%.12%.1\n(.-)\n## 1%.12%.0\n") or ""
	local n1 = 0
	for _ in ("\n" .. prev):gmatch("\n%- ") do n1 = n1 + 1 end
	check(n1 == 3, "1.12.1's section under it is untouched: three entries")
end

------------------------------------------------------------------------
-- 6. The version; What's New is left alone
------------------------------------------------------------------------
do
	-- The exact version is pinned in tests/run.lua. What holds from this build on: the TOC is at 1.12.2 or later.
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	a, b, c = tonumber(a) or 0, tonumber(b) or 0, tonumber(c) or 0
	check(a > 1 or (a == 1 and (b > 12 or (b == 12 and c >= 2))), "the TOC's version is 1.12.2 or later: " .. ver)
	-- no card and no update for a one-line hotfix: a player on 1.12.1 who has seen its update is shown nothing new
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "1.12.2"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local has = false
	for _, e in ipairs(n.WhatsNew.ENTRIES) do if e.v == "1.12.2" then has = true end end
	check(not has, "What's New has no entry for 1.12.2")
	check(not (_G.BagSmithWhatsNew and _G.BagSmithWhatsNew:IsShown()), "and nothing pops up at login for a player who has seen 1.12.1's")
	check((n.errors or 0) == 0, "no errors")
end
