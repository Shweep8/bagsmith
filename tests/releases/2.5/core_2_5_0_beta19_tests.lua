-- ======== 2.5.0-beta19: BagSmith's windows with a controller: prompts, glow, the triggers, after a fight ========
-- Shweep (12 Dec): "Can you double-check if when the loot window pops up you're able to swap to that window and it's
-- clear and understandable how to swap to it" ("I'm speaking of loot helper"), then, on the findings: "Yes please and
-- make sure moving between things is intuitive for all them". Core/Controller.lua: C.windows, C:WindowFace (the bags'
-- glow and the game's jump hints on a window), C:WindowFirst / f.ctlFirst, C:WindowShown, C:HandOverWindows (after a
-- fight, and when the Controller UI comes on), StripList's "window" kind (Select, Switch Window, Back's own word) and
-- the triggers on the icon picker's, the strip refreshed as the choice moves (WindowChosen), the glow following a look
-- switch. Core/MakeRoom.lua and Core/Disenchant.lua: their first stops. Frames/SettingsPanel.lua: Back's word (Fold or
-- Close, Panel:FoldFromInside(dry)). Core/Disenchant.lua: the offer's Ask Later. Core/KeyBinds.lua: the key capture
-- plain. tests/controller.lua: the game's LT / RT and its jump hints (pad.trigger, pad.refreshHints, from
-- FrameControlsManager.lua).
-- (by design since 2.5.0: the release itself, 2.5.0 with no beta mark, is later than any beta, and its notes were
-- consolidated at production; core_2_5_0_tests.lua pins the 2.5.0 section as shipped)
local RELEASED_25 = (function() local f = io.open("BagSmith/BagSmith.toc", "rb"); local t = f and f:read("*a") or ""; if f then f:close() end; local v = t:match("\n## Version: ([^\n]+)\n") or ""; return not v:find("^2%.5%.0%-") end)()

local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function shownIn(pad, f) for _, x in ipairs(pad.shown) do if x == f then return true end end return false end
local function stripOf(pad, name) for _, ft in ipairs(pad.footers) do if ft.name == name then return ft end end end
local function words(pad, name) local ft = stripOf(pad, name); return (ft and ft.shown) and pad.prompts(ft) or {} end
local function glowing(f) local face = f.ctlFace; return (face and face.ctlGlow and face.ctlGlow:IsShown()) and true or false end
local function hint(f, which) local face = f.ctlFace; local h = face and face.ctlHints and face.ctlHints[which]; return (h and h:IsShown()) and true or false end
local function at(f, x, y) f.GetCenter = function() return x, y end end

------------------------------------------------------------------------
-- 1. The Loot Helper beside the loot window, with your bags open
------------------------------------------------------------------------
local loot = {}
_G.GetNumLootItems = function() return #loot end
_G.GetLootSlotType = function(i) return loot[i] and 1 or 0 end
_G.GetLootSlotLink = function(i) return loot[i] and ("|Hitem:" .. loot[i].id .. ":0|h[" .. loot[i].name .. "]|h") end
_G.GetLootSlotInfo = function(i) local l = loot[i]; if l then return "icon", l.name, l.qty or 1, nil, l.q or 1 end end
_G.LootSlot = function() end
local function bootLoot()
	package.loaded.mock = nil
	local M = require("mock")
	local pad = dofile("tests/controller.lua")(M, { on = true })
	M.sizes[0] = 4; for b = 1, 5 do M.sizes[b] = 0 end
	M.put(0, 1, { id = 9701, name = "Broken Fang", q = 0, class = 15, subclass = 0, price = 3 })
	M.put(0, 2, { id = 9702, name = "Linen Belt", q = 1, class = 4, subclass = 1, price = 22, equip = "INVTYPE_WAIST" })
	M.put(0, 3, { id = 9703, name = "Linen Cloth", q = 1, count = 5, stack = 20, class = 7, subclass = 5, price = 1 })
	M.put(0, 4, { id = 9703, name = "Linen Cloth", q = 1, count = 7, stack = 20, class = 7, subclass = 5, price = 1 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern", makeRoom = true, makeRoomValue = "vendor" } }, whatsNewSeen = "2.4.0" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local realInfo = C_Item.GetItemInfo
	C_Item.GetItemInfo = function(id)
		local num = tonumber(tostring(id):match("item:(%d+)")) or id
		if num == 9710 then return "Shiny Ring", nil, 2, nil, nil, nil, nil, 1, nil, nil, 500 end
		return realInfo(id)
	end
	_G.LootFrame = CreateFrame("Frame", "LootFrame", UIParent); LootFrame.GetRight = function() return 300 end; LootFrame.GetTop = function() return 700 end
	return n, M, pad
end
local function settle(M) for _ = 1, 3 do M.runTimers() end end
local function openLoot(M) LootFrame:Show(); loot = { { id = 9710, name = "Shiny Ring", q = 2 } }; M.fire("LOOT_OPENED"); settle(M) end

do
	local n, M, pad = bootLoot()
	local C, V = n.Controller, n.Window.main
	n.Window:Show(); for _ = 1, 6 do M.runTimers() end
	-- the game's windows, left to right: its loot window, the Loot Helper beside it, then your bags
	at(LootFrame, 150, 500); at(V.frame, 900, 400)
	pad.fcm:FrameShown(LootFrame, false, false)   -- the game's own window, shown beside the bags
	check(pad.focused == V.frame and has(words(pad, "BagSmithBagsPrompts"), "PADLTRIGGER/PADRTRIGGER Switch Window"), "(setup) your bags have the controller; Switch Window under them (the loot window is open)")
	openLoot(M)
	local h = n.MakeRoom.frame
	at(h, 450, 500)
	check(h and h:IsShown() and pad.focused == h and C.popupFocus == h, "the Loot Helper appears and has the controller at once")
	local w = words(pad, "BagSmithMakeRoomPrompts")
	check(has(w, "PAD1 Select") and has(w, "PADLTRIGGER/PADRTRIGGER Switch Window") and has(w, "PAD2 Close") and #w == 3, "its strip: Select, Switch Window, Close (" .. table.concat(w, ", ") .. ")")
	check(not stripOf(pad, "BagSmithBagsPrompts").shown, "the bags' strip goes while it has the controller")
	check(glowing(h) and not (V.ctlGlow and V.ctlGlow:IsShown()), "it glows, as the bags do; the bags don't")
	check(pad.current and pad.current.choosable and pad.current.dotFill:IsShown() and pad.current.name:GetText() == "Linen Cloth", "it starts on the way to make room already chosen (" .. tostring(pad.current and pad.current.name and pad.current.name:GetText()) .. ")")
	check(pad.current ~= h.act, "never on the button that does it")
	pad.refreshHints()
	check(V.ctlHints and V.ctlHints.right and V.ctlHints.right:IsShown(), "the game's RT picture on your bags, the window to its right")
	check(type(h.ShowLeftJumpHint) == "function" and type(h.ShowRightJumpHint) == "function" and type(h.ShowFocusJumpHint) == "function", "it answers the game's calls for its own LT / RT pictures")
	-- RT: to your bags; the Loot Helper wears LT
	check(pad.trigger("right") and pad.focused == V.frame, "RT: your bags")
	check(not glowing(h) and not stripOf(pad, "BagSmithMakeRoomPrompts").shown and stripOf(pad, "BagSmithBagsPrompts").shown, "its glow and strip go, the bags' come back")
	check(hint(h, "left"), "the Loot Helper shows LT, the way back to it")
	-- LT: back, where you were in it
	local chosen = pad.lastButton[h]
	check(pad.trigger("left") and pad.focused == h and glowing(h) and stripOf(pad, "BagSmithMakeRoomPrompts").shown, "LT: the Loot Helper again, lit, its strip under it")
	check(pad.current == chosen and chosen ~= nil, "on the row you left")
	check(not hint(h, "left") and not hint(h, "right"), "no picture on the window you're in")
	-- LT again: the game's loot window (its own)
	check(pad.trigger("left") and pad.focused == LootFrame and hint(h, "right"), "LT: the game's loot window; the Loot Helper shows RT")
	pad.trigger("right")
	-- B: closes it, back where it came from
	pad.back(h); settle(M)
	check(not h:IsShown() and pad.focused == V.frame and not glowing(h), "B closes it: your bags have the controller again")
	-- another way chosen with Select: the Loot Helper starts there the next time, not on the first
	openLoot(M)
	local other
	for _, list in ipairs({ h.destroyRows, h.combineRows }) do
		for _, r in ipairs(list) do if r:IsShown() and r.choosable and not r.dotFill:IsShown() then other = other or r end end
	end
	check(other ~= nil, "(setup) another way to make room, not chosen")
	pad.select(h, other); pad.click(other); settle(M)
	check(other.dotFill:IsShown(), "Select on it chooses it")
	check(h.ctlFirst(h) == other, "its first stop is the way chosen now, not the first one listed")
	pad.back(h); settle(M)
	openLoot(M)
	check(pad.focused == h and pad.current and pad.current.dotFill:IsShown(), "opened again (a new choice each time it opens): it starts on the way it has chosen")
	pad.back(h); settle(M)
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Opened in a fight, or before the Controller UI was on: handed over once it can be
------------------------------------------------------------------------
do
	local n, M, pad = bootLoot()
	local C = n.Controller
	pad.calls = {}
	pad.fight(true)
	openLoot(M)
	local h = n.MakeRoom.frame
	check(h:IsShown() and not h.ctlOpen and not shownIn(pad, h), "looting in a fight: the Loot Helper shows, the controller can't have it yet")
	pad.fight(false); settle(M)
	check(h.ctlOpen and pad.focused == h and glowing(h) and stripOf(pad, "BagSmithMakeRoomPrompts").shown, "the fight ends: it has the controller, lit, with its strip")
	check(pad.current and pad.current.name and pad.current.name:GetText() == "Linen Cloth", "on its chosen way")
	local refused
	for _, c in ipairs(pad.calls) do if c:find("^BLOCKED") then refused = c end end
	check(not refused, "nothing refused in the fight (" .. tostring(refused) .. ")")
	pad.back(h); settle(M)
	-- the Controller UI turned on with it open
	pad.switch(false); C:Disable()
	openLoot(M)
	check(h:IsShown() and not h.ctlOpen, "(setup) open with the Controller UI off")
	pad.switch(true); C:Enable(); settle(M)
	check(h.ctlOpen and pad.focused == h and glowing(h), "the Controller UI comes on: it's handed over")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Every window: its strip, its glow, and Back's own word
------------------------------------------------------------------------
local S = dofile("tests/navsweep.lua")
do
	local n, M, pad = S.boot({ skin = "modern" })
	local V = n.Window.main
	local function open(fn) local ok, err = pcall(fn); S.settle(M); return ok, err end
	local list = {
		{ "Settings", function() n.SettingsPanel:Open("window") end, "BagSmithSettings" },
		{ "What's New", function() n.WhatsNew:ShowLatest() end, "BagSmithWhatsNew" },
		{ "the Disenchant Helper", function() n.db.deEnabled = true; _G.IsSpellKnown = function(id) return id == 13262 end; n.Disenchant:Show(); _G.IsSpellKnown = nil end, "BagSmithDisenchant" },
		{ "its DE Exclusion List", function() n.Disenchant:ManageNever() end, "BagSmithDisenchantNever" },
		{ "the Loot Helper", function() n.MakeRoom:Show() end, "BagSmithMakeRoom" },
		{ "Moved Items", function() n.Sections:MovedWindow():Show() end, "BagSmithMovedItems" },
		{ "Sections on a Tab", function() n.Sections:OpenSheetSections("All") end, "BagSmithSheetSections" },
	}
	for _, o in ipairs(list) do
		local ok, err = open(o[2])
		local f = _G[o[3]]
		check(ok and f and f:IsShown() and pad.focused == f, o[1] .. ": the controller's (" .. tostring(err or "") .. ")")
		if f and f:IsShown() then
			local w = words(pad, o[3] .. "Prompts")
			check(has(w, "PAD1 Select") and has(w, "PAD2 Close"), o[1] .. ": Select and Close under it (" .. table.concat(w, ", ") .. ")")
			check(has(w, "PADLTRIGGER/PADRTRIGGER Switch Window"), o[1] .. ": Switch Window, your bags being open too")
			check(glowing(f) and not (V.ctlGlow and V.ctlGlow:IsShown()), o[1] .. ": it glows, the bags don't")
			pad.back(f); S.settle(M)
			check(not f:IsShown() and not glowing(f) and not stripOf(pad, o[3] .. "Prompts").shown, o[1] .. ": B closes it, glow and strip with it")
		end
	end
	-- the bags closed: nowhere to switch to
	V:Hide(); S.settle(M)
	open(function() n.MakeRoom:Show() end)
	local w = words(pad, "BagSmithMakeRoomPrompts")
	check(not has(w, "PADLTRIGGER/PADRTRIGGER Switch Window") and has(w, "PAD2 Close"), "the only window: no Switch Window (" .. table.concat(w, ", ") .. ")")
	pad.back(n.MakeRoom.frame); S.settle(M)
	-- the icon picker: its own strip, the triggers in it too
	V:Show(); S.settle(M)
	open(function() n.IconPicker:Open("All", V) end)
	check(has(words(pad, "BagSmithIconPickerPrompts"), "PADLTRIGGER/PADRTRIGGER Switch Window") and glowing(_G.BagSmithIconPicker), "the icon picker: Switch Window in its strip, and it glows")
	pad.back(_G.BagSmithIconPicker); S.settle(M)
	-- the Disenchant Helper's offer: Back is Ask Later
	local DE = n.Disenchant
	local okOffer = pcall(function() DE:OfferFrame():Show() end); S.settle(M)
	local of = _G.BagSmithDisenchantOffer
	if okOffer and of and of:IsShown() then
		check(has(words(pad, "BagSmithDisenchantOfferPrompts"), "PAD2 Ask Later"), "the Disenchant Helper's offer: Back says Ask Later, which it is")
		of:Hide(); S.settle(M)
	end
	-- the key capture covers the screen: no glow, no strip
	local KB = n.KeyBinds
	if KB and KB.Capture then
		pcall(KB.Capture, KB, "BAGSMITH_TOGGLE", function() end); S.settle(M)
		local kc = _G.BagSmithKeyCapture
		check(kc and kc.ctlPlain and not glowing(kc) and not stripOf(pad, "BagSmithKeyCapturePrompts"), "the key capture: no glow or strip round the screen")
		if KB.CancelCapture then KB:CancelCapture() end; S.settle(M)
	end
	check((n.errors or 0) == 0, "every window: no errors")
end

-- the Disenchant Helper, with greens in the bags: it starts on the item chosen to disenchant
do
	_G.IsSpellKnown = function(id) return id == 13262 end
	_G.GetNumSkillLines = function() return 2 end
	_G.GetSkillLineInfo = function(i) if i == 1 then return "Professions", true end return "Enchanting", false, nil, 150 end
	_G.RegisterStateDriver = _G.RegisterStateDriver or function() end
	_G.UnregisterStateDriver = _G.UnregisterStateDriver or function() end
	local items = {
		{ id = 7001, name = "Sturdy Boots", q = 2, count = 1, class = 4, subclass = 1, price = 500, ilvl = 23, equip = "INVTYPE_FEET" },
		{ id = 7003, name = "Fine Sword", q = 2, count = 1, class = 2, subclass = 7, price = 900, ilvl = 25, equip = "INVTYPE_WEAPON" },
	}
	local n, M, pad = S.boot({ skin = "modern", deEnabled = true }, items)
	n.Disenchant:Show(); S.settle(M)
	local df = n.Disenchant.frame
	local chosen
	for _, r in ipairs(df.rows or {}) do if r:IsShown() and r.entry and r.dotFill:IsShown() then chosen = r end end
	check(chosen ~= nil, "(setup) the Disenchant Helper has an item chosen")
	check(pad.focused == df and pad.current == chosen, "the Disenchant Helper starts on the item chosen to disenchant (" .. tostring(chosen and chosen.entry and chosen.entry.name) .. ")")
	check(has(words(pad, "BagSmithDisenchantPrompts"), "PAD2 Close") and glowing(df), "its strip and glow")
	_G.IsSpellKnown, _G.GetNumSkillLines, _G.GetSkillLineInfo = nil, nil, nil
	check((n.errors or 0) == 0, "the Disenchant Helper: no errors")
end

------------------------------------------------------------------------
-- 4. Settings: Back says what it does there (Fold inside an open card, else Close)
------------------------------------------------------------------------
do
	local n, M, pad = S.boot({ skin = "modern" })
	local P, C = n.SettingsPanel, n.Controller
	P:Open("window"); S.settle(M)
	local f = P.frame
	local line
	for _, w in ipairs(P.pools.more or {}) do if w:IsShown() then line = w; break end end
	check(line ~= nil, "(setup) Windows has a folded card")
	pad.select(f, line); pad.click(line); S.settle(M)
	local open = P:FoldLine(line.key)
	local inside
	for _, s in ipairs(C:StopsIn(f)) do
		local _, y = s.b:GetCenter()
		if s.b ~= open and y < open:GetBottom() and y > open:GetBottom() - P.openSpan.h and s.inView then inside = s.b; break end
	end
	check(inside ~= nil, "(setup) a control inside the open card")
	local ft = stripOf(pad, "BagSmithSettingsPrompts")
	local before = ft and ft.refreshes or 0
	pad.select(f, inside); S.settle(M)
	check(ft and ft.refreshes > before, "the strip is drawn again as the choice moves (the game reads its words then)")
	check(has(words(pad, "BagSmithSettingsPrompts"), "PAD2 Fold"), "inside the open card: Back says Fold")
	check(P.moreOpen[line.key], "and asking changed nothing (the card still open)")
	pad.select(f, open); S.settle(M)
	check(has(words(pad, "BagSmithSettingsPrompts"), "PAD2 Close"), "on its line: Back says Close")
	pad.select(f, inside); S.settle(M)
	pad.back(f); S.settle(M)
	check(not P.moreOpen[line.key] and f:IsShown(), "B inside: folds it, as before")
	check(has(words(pad, "BagSmithSettingsPrompts"), "PAD2 Close"), "and the word is Close again")
	-- the look switched with Settings open: its glow follows
	local face = f.ctlFace
	check(face and face.ctlGlow == face.ctlGlows.modern, "(setup) Modern's glow")
	n:Set("skin", "classic"); S.settle(M)
	local classicOn = f.classicState and f.classicState.on
	check(not classicOn or (face.ctlGlow == face.ctlGlows.classic and face.ctlGlow:IsShown() and not face.ctlGlows.modern:IsShown()), "Classic: the glow follows the look")
	check((n.errors or 0) == 0, "Settings: no errors")
end

------------------------------------------------------------------------
-- 5. The notes and the version
------------------------------------------------------------------------
do
	local log = io.open("BagSmith/CHANGELOG.md"):read("*a")
	local sec = ("\n" .. log):match("\n## 2%.5%.0\n(.-)\n## ")
	local flat = sec:gsub("\n%s*", " ")
	check(RELEASED_25 or flat:find("Loot Helper", 1, true) ~= nil and flat:find("Switch Window", 1, true) ~= nil, "the notes: BagSmith's windows with the triggers")   -- (by design since 2.5.0: RELEASED_25)
	check(not flat:find("%f[%a][ABXY]%f[%A]") and not flat:find("LT", 1, true) and not flat:find("RT", 1, true), "no button letters")
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(RELEASED_25 or (tonumber(toc:match("## Version: 2%.5%.0%-beta(%d+)")) or 0) >= 19, "the version: 2.5.0-beta19 (or a later beta)")   -- (by design since 2.5.0: RELEASED_25)
end
