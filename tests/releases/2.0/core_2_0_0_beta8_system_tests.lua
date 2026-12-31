-- ======== 2.0.0-beta8: General and the System pages redone ========
-- The Settings redesign reaches the last pages that were still laid out the old way: General, at the top of the list,
-- and the five pages under System: Keybindings, Addon Sources, Profile, Plugins and Advanced. The pattern is the one
-- Shweep settled with the mockup on 26 Nov, as on every page redone since beta1: the page's name is its title, a line
-- says what the page is for, what most players set sits on a plain card, and the rest is in folded More cards that say
-- in a line what they hold. New in this beta is the callout: explanation that is not a setting, in a box of its own at
-- the foot of a page, always showing (Keybindings' Item Menu, Plugins' Build a plugin).
--   General: how BagSmith opens on a plain card; Tooltips, Blizzard's Interface and Notices folded.
--   Keybindings: the keys on a plain card; what Alt+Left-click does as a callout.
--   Addon Sources: no plain card; Auction Prices, ItemTree and Pawn folded, each saying the state its heading carried.
--   Profile: which profile this character uses, making one and the list of them on a plain card; Shared Between
--   Characters and Profile Codes folded.
--   Plugins: the installed plugins on a plain card; the featured one on a card of its own under a quiet caption, "Featured plugins",
--   only while it is not installed; how to build a plugin as a callout.
--   Advanced: its switch on a plain card; Troubleshooting Commands and Reset folded.
-- Nothing saved changes: every setting keeps its key, its name, its help and what it saves, a search still finds
-- every row under the heading it had, and a link to a heading these pages had still lands.
-- The mock draws nothing: what is tested is what each piece is told (its text, its place, its color). How a page looks
-- in the game is Shweep's to see.

-- ---- other addons, as the older sets fake them (tests/releases/1.10/core_1_10_0_beta9_tests.lua, 1.6's set)
local function noPawn()
	_G.PawnShouldItemLinkHaveUpgradeArrow, _G.PawnGetItemData, _G.PawnIsItemAnUpgrade, _G.PawnBigUpgradeThreshold, _G.PawnCommon, _G.PawnIsInitialized = nil, nil, nil, nil, nil, nil
end
-- advisor: false for Pawn with its bag upgrade advisor switched off
local function fakePawn(advisor)
	_G.PawnShouldItemLinkHaveUpgradeArrow = function() return false end
	_G.PawnCommon = { ShowBagUpgradeAdvisor = advisor ~= false }
end
local function fakeItemTree()
	return { version = 1, IsReady = function() return true end, RequestData = function() end, RegisterReadyCallback = function() end, RegisterChangeCallback = function() end,
		GetItemFacts = function(id) return { itemId = id, known = false } end }
end
local function fakeAuctionator()
	return { API = { v1 = { GetAuctionPriceByItemLink = function() return 40 end, GetAuctionPriceByItemID = function() return 40 end,
		GetAuctionAgeByItemLink = function() return 1 end, GetAuctionAgeByItemID = function() return 1 end } } }
end
local function fakeBlackthornes() return { version = 1, GetPrice = function() return 55 end, GetPriceAge = function() return 60 end } end
-- the game's list of installed addons, as tests/plugins/plugins_api_tests.lua models it: entries are
-- { name, title, notes, meta = {...}, loaded, enabled, deps }
local function installAddOns(entries)
	_G.Enum = _G.Enum or {}; _G.Enum.AddOnEnableState = { None = 0, Some = 1, All = 2 }
	local function find(x) if type(x) == "number" then return entries[x] end for _, e in ipairs(entries) do if e.name == x then return e end end end
	_G.C_AddOns = {
		GetNumAddOns = function() return #entries end,
		GetAddOnInfo = function(x) local e = find(x); if not e then error("no such addon") end return e.name, e.title or e.name, e.notes or "", e.loadable ~= false, e.reason or "" end,
		GetAddOnMetadata = function(x, field) local e = find(x); return e and e.meta and e.meta[field] or nil end,
		IsAddOnLoaded = function(x) local e = find(x); return e and e.loaded or false end,
		GetAddOnEnableState = function(x) local e = find(x); if not e then return 0 end; return e.enabled and 2 or 0 end,
		EnableAddOn = function(x) local e = find(x); e.enabled = true end,
		DisableAddOn = function(x) local e = find(x); e.enabled = false end,
		GetAddOnDependencies = function(x) local e = find(x); if e and e.deps then return unpack(e.deps) end end,
		IsAddOnLoadable = function(x) local e = find(x); if not e then return false, "MISSING" end; return e.loadable ~= false, e.reason or "" end,
	}
end
-- the game's key bindings: binds is { [key] = action }
local function gameKeys(binds, saved)
	if not binds then
		_G.GetBindingKey, _G.GetBindingAction, _G.SetBinding, _G.SaveBindings, _G.GetCurrentBindingSet = nil, nil, nil, nil, nil
		return
	end
	_G.GetBindingKey = function(action) local out = {}; for k, a in pairs(binds) do if a == action then out[#out + 1] = k end end; table.sort(out); return unpack(out) end
	_G.GetBindingAction = function(key) return binds[key] or "" end
	_G.SetBinding = function(key, action) binds[key] = action; return true end
	_G.SaveBindings = function() if saved then saved.n = (saved.n or 0) + 1 end end
	_G.GetCurrentBindingSet = function() return 1 end
end
-- o.ah, o.bts: a price addon is installed; o.it: ItemTree is; o.pawn: Pawn is ("off": with its advisor off);
-- o.addons: the game's addon list (plugins); o.binds: the game's key bindings; o.profiles: more saved profiles
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	for name, prof in pairs(o.profiles or {}) do _G.BagSmithDB.profiles[name] = prof end
	_G.BagSmithWhatsNew = nil
	_G.Auctionator = o.ah and fakeAuctionator() or nil
	_G.BlackthornesTS_API = o.bts and fakeBlackthornes() or nil
	_G.ItemTreeAPI = o.it and fakeItemTree() or nil
	if o.pawn then fakePawn(o.pawn ~= "off") else noPawn() end
	gameKeys(o.binds, o.saved)
	_G.GetModifiedClick = nil
	if o.addons then
		installAddOns(o.addons)
		_G.UnitGUID = function() return "Player-1-TESTER" end   -- the game keeps an addon's on or off by the player's GUID
	else
		_G.UnitGUID = nil
	end
	local n = M.loadAddon("BagSmith")
	if n.Locale then n.Locale.Choices = function() return {} end end   -- (by design since 2.8.0-beta1: with a language file there, General starts with the Language card; that card is checked in 2.8's own set, and this page here as it is without it)
	n.version = "2.0.0-beta8"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
-- everything a boot may have put in the game's globals, taken away again
local function tidy()
	_G.Auctionator, _G.BlackthornesTS_API, _G.ItemTreeAPI, _G.GetModifiedClick, _G.UnitGUID = nil, nil, nil, nil, nil
	noPawn(); gameKeys(nil)
end

local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title .. " = " .. tostring(w.summary) end; return table.concat(t, " | ") end
local function openOnes(P) local t = {}; for _, w in ipairs(shown(P, "more")) do if w.open then t[#t + 1] = w.title end end; return table.concat(t, "|") end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function tick(M, r, on) r.box:SetChecked(on); r.box:GetScript("OnClick")(r.box); M.runTimers() end
local function go(P, M, page) P:ShowPage(page); M.runTimers() end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function keysShown(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	return t
end
local function keyList(P)
	local t = {}
	for k in pairs(keysShown(P)) do t[#t + 1] = k end
	table.sort(t)
	return table.concat(t, ",")
end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function said(P) return table.concat(texts(P), " // ") end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function titles(P) local t = {}; for _, h in ipairs(shown(P, "ptitle")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function captions(P) local t = {}; for _, w in ipairs(shown(P, "caption")) do t[#t + 1] = tostring(w.label) end; return table.concat(t, "|") end
local function notes(P) local t = {}; for _, w in ipairs(shown(P, "note")) do t[#t + 1] = tostring(w.title) end; return table.concat(t, "|") end
local function note(P, title) for _, w in ipairs(shown(P, "note")) do if w.title == title then return w end end end
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
local function bottom(w) return top(w) + w:GetHeight() end
local function inside(c, w) return c ~= nil and w ~= nil and top(c) <= top(w) and bottom(w) <= bottom(c) end
-- the heading a row is listed under (search results): the last one above it; and the page name above that
local function headOver(P, w)
	local best
	for _, h in ipairs(shown(P, "head")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best
end
local function under(P, w) local h = headOver(P, w); return h and h.text.text or nil end
local function onPage(P, w)
	local best
	for _, h in ipairs(shown(P, "ptitle")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function openAll(P, M) P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers() end
local function same(c, r, g, b) return c ~= nil and math.abs(c[1] - r) < 1e-6 and math.abs(c[2] - g) < 1e-6 and math.abs(c[3] - b) < 1e-6 end
local function btn(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
local function btns(P) local t = {}; for _, b in ipairs(shown(P, "btn")) do t[#t + 1] = b.label.text end; table.sort(t); return table.concat(t, "|") end
-- everything saved, as one string, to see that nothing changed
local function ser(v, seen)
	local t = type(v); if t ~= "table" then return t .. ":" .. tostring(v) end
	seen = seen or {}; if seen[v] then return "<cycle>" end; seen[v] = true
	local keys = {}; for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local out = {}; for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. "=" .. ser(v[k], seen) end
	return "{" .. table.concat(out, ",") .. "}"
end
-- a profile's settings one by one, and the names of those that differ between two such readings
local function snap(db) local t = {}; for k, v in pairs(db) do t[k] = ser(v) end; return t end
local function differ(a, b)
	local d = {}
	for k in pairs(a) do if a[k] ~= b[k] then d[#d + 1] = tostring(k) end end
	for k in pairs(b) do if a[k] == nil then d[#d + 1] = tostring(k) end end
	table.sort(d)
	return table.concat(d, ",")
end
-- the settings a change tells the rest of BagSmith about, in order
local function heard(n) local t = {}; n:OnSignal("SETTINGS_CHANGED", function(key) t[#t + 1] = tostring(key) end); return t end
-- the settings named since a place in that list (a notice that names none, "everything may have changed", is left out)
local function told(t, at) local out = {}; for i = at + 1, #t do if t[i] ~= "nil" then out[#out + 1] = t[i] end end; return table.concat(out, ",") end
-- the profiles list: each row's words, then A where Assign shows, C where Copy does, D where Delete does
local function profs(l)
	local t = {}
	for _, r in ipairs(l and l.rows or {}) do
		if r:IsShown() then t[#t + 1] = tostring(r.text.text) .. " " .. (r.use:IsShown() and "A" or "") .. (r.copy:IsShown() and "C" or "") .. (r.del:IsShown() and "D" or "") end
	end
	return table.concat(t, "|")
end
local function prow(P, name) local l = shown(P, "profiles")[1]; for _, r in ipairs(l and l.rows or {}) do if r:IsShown() and r.name == name then return r end end end
-- A page as words, top to bottom, one line for each thing on it: its title, its texts, its rows with their names and
-- helps, its folded cards (+ closed, - open) and callouts. Cards' own boxes and the hairlines between rows are left
-- out. This is how the set says "exactly these rows, in this order, word for word".
local KINDS = { "pagetitle", "ptitle", "head", "text", "caption", "more", "note", "check", "dropdown", "btn", "cmd", "edit", "profiles", "bind", "feat", "plug", "pnotice",
	"seg", "pick", "step", "color", "toggles", "sub", "list", "steps" }
local function describe(kind, w)
	if kind == "pagetitle" then return "<" .. tostring(w.text.text) .. ">" end
	if kind == "ptitle" then return "## " .. tostring(w.text.text) end
	if kind == "head" then return "== " .. tostring(w.text.text) .. ((w.state and w.state:IsShown()) and (" :: " .. tostring(w.state.text)) or "") end
	if kind == "text" then return "T: " .. tostring(w.text.text) end
	if kind == "caption" then return "(" .. tostring(w.label) .. ")" end
	if kind == "more" then return (w.open and "- " or "+ ") .. tostring(w.title) .. " = " .. tostring(w.summary) end
	if kind == "note" then return "(i) " .. tostring(w.title) end
	if kind == "check" then
		return (w.box:GetChecked() and "[x] " or "[ ] ") .. tostring(w.key) .. ": " .. tostring(w.text.text) .. (w.help:IsShown() and (" // " .. tostring(w.help.text)) or "")
			.. ((w.info and w.info:IsShown()) and (" (i) " .. tostring(w.info.lines[1])) or "") .. (w.box:IsEnabled() and "" or " ~")
	end
	if kind == "dropdown" then return "[v] " .. tostring(w.key) .. ": " .. tostring(w.text.text) .. " = " .. tostring(w.btn.label.text) .. (w.help:IsShown() and (" // " .. tostring(w.help.text)) or "") end
	if kind == "btn" then return "[" .. tostring(w.label.text) .. "]" end
	if kind == "cmd" then return "$ " .. tostring(w.cmd.text) .. " : " .. tostring(w.desc.text) end
	if kind == "edit" then return "[____] [" .. tostring(w.go.label.text) .. "]" end
	if kind == "profiles" then return "{" .. profs(w) .. "}" end
	if kind == "bind" then return "key " .. tostring(w.action) .. ": " .. tostring(w.text.text) .. " = " .. tostring(w.key.text) end
	if kind == "feat" then return "* " .. tostring(w.text.text) .. " // " .. tostring(w.help.text) end
	if kind == "plug" then return "# " .. tostring(w.text.text) .. " // " .. tostring(w.meta.text) .. " // " .. tostring(w.status.text) .. (w.box:IsShown() and (w.box:GetChecked() and " [x]" or " [ ]") or "") end
	if kind == "pnotice" then return "! " .. tostring(w.text.text) end
	return kind .. ": " .. tostring(w.key or w.label or (w.text and w.text.text))
end
local function outline(P)
	local t = {}
	for _, kind in ipairs(KINDS) do for _, w in ipairs(shown(P, kind)) do t[#t + 1] = { top(w), left(w), describe(kind, w) } end end
	table.sort(t, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
	local out = {}
	for i, r in ipairs(t) do out[i] = r[3] end
	return table.concat(out, "\n")
end
-- lines and lists of lines, as one outline
local function L(...)
	local t = {}
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if type(v) == "table" then for _, s in ipairs(v) do t[#t + 1] = s end elseif v ~= nil then t[#t + 1] = v end
	end
	return table.concat(t, "\n")
end
-- where two outlines first part (said when a check fails)
local function parts(got, want)
	if got == want then return "" end
	local a, b = {}, {}
	for s in (got .. "\n"):gmatch("(.-)\n") do a[#a + 1] = s end
	for s in (want .. "\n"):gmatch("(.-)\n") do b[#b + 1] = s end
	for i = 1, math.max(#a, #b) do if a[i] ~= b[i] then return " (line " .. i .. " is \"" .. tostring(a[i]) .. "\", not \"" .. tostring(b[i]) .. "\")" end end
	return ""
end
-- the part of search results that is one page's: the lines after its name, up to the next page's name
local function resultsOf(P, pageName)
	local out, on = {}, false
	for s in (outline(P) .. "\n"):gmatch("(.-)\n") do
		if s:sub(1, 3) == "## " then on = s == "## " .. pageName
		elseif on then out[#out + 1] = s end
	end
	return table.concat(out, "\n")
end

local MEDIA = "Interface\\AddOns\\BagSmith\\Media\\"
local LOOKS = { "modern", "classic" }

-- ---- the words of the six pages
-- (by design since 2.0.0-beta11: sentence breaks: a line that runs past its width breaks between its sentences, so ten of
-- these hold a line break where they had a space between two sentences, as the row or text now shows them. Each is marked.
-- The words themselves are unchanged.)
local GENERAL_TEXT = "How BagSmith opens, what it adds to tooltips, and what it tells you."
local BAG_NAME = "Open with the Bag Keybind (B)"
local BAG_HELP = "Turn off to keep Blizzard's bags on B.\nYou can still open BagSmith from the minimap button or /bs."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local MINIMAP_HELP = "With it off, you can still open BagSmith with /bs or from the game's addon list."
local FADE_HELP = "The button only appears when you point at the minimap."
local TIP_INV_HELP = "Any item's tooltip lists how many your characters on this realm have, in their bags, bank and gear, with the total."
-- (by design since 2.0.0-beta31: TradeSkillMaster is the third price addon)
local TIP_AH_HELP = "Your items' tooltips show what one sells for at the auction house, and how old that price is. Needs Auctionator, Blackthornes Tradeskills or TradeSkillMaster."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #2)
local HELP_TIPS_HELP = "Explains BagSmith's buttons, columns and marks when you point at them.\nItem tooltips always show."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local BANK_HELP = "Opens your bank in a BagSmith window instead of Blizzard's."
local NO_BANK_TEXT = "This game version can't replace the bank window. Your bank opens in Blizzard's window, and you can still see it on BagSmith's Bank tab."
local BAR_HELP = "Hides the game's row of bag buttons. BagSmith's own bag bar, from the button at the bottom right of your bags, does the same job."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #3: the new help is shown as one text, without that break)
local QUIET_HELP = "Stops BagSmith's hello in chat when you log in."
-- (by design since 2.0.0-beta16, Shweep: "\"anytime\" not \"any time\"", and "yes fix \"anytime\" everywhere")
local WHATSNEW_HELP = "After a big update, shows what's new the first time you open your bags.\nThe What's New button shows it anytime."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local KEYS_TEXT = "Click Set Key and press a key. Shift, Ctrl and Alt combinations work, and Esc cancels. These are also in the game's Keybindings under BagSmith."
local MENU_TEXT = "Alt+Left-click an item for BagSmith's item menu: move it to a section, favorite it, mark it as junk or track it as a currency."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 8 #1)
local ADDONS_TEXT = "BagSmith works with these addons when you have them. None are required."
local PRICES_TEXT = "Used for the AH Price column, section headers, item tooltips and both helpers."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #1 and audit #21)
local SOURCE_HELP = "Automatic uses the first one you have, in the order listed."
local TREE_TEXT = "Knows what your items are for on this character."
local RULES_HELP = "Adds rules such as Used by My Professions and Needed for a Quest."
local TREE_LOOT_HELP = "Won't suggest an item ItemTree says to keep, or one BagSmith hasn't heard back about yet. Your junk can still be suggested, and Clear Soul Shards doesn't ask ItemTree."   -- (by design since 2.3.0-beta1: the plain-words pass, audit #20)
local TREE_DE_HELP = "Holds back gear ItemTree says to keep, or gear BagSmith hasn't heard back about yet. Gear it keeps for its dust can still be disenchanted."   -- (by design since 2.3.0-beta1: the plain-words pass, audit #20)
local PAWN_TEXT = "Used for the upgrade arrow on your icons, the Upgrade column in List view and both helpers."   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)   -- (by design since 2.3.0-beta1: the plain-words pass, audit #21)
local UPG_SOURCE_HELP = "Automatic uses the first one you have with its bag arrows on, in the order listed."
local UPG_WORKS_NONE = "Works with: Pawn (not installed), Sharpie's Gear Judge (not installed), Forever Leveling BiS (not installed)"
local UPG_WORKS_PAWN = "Works with: Pawn (installed), Sharpie's Gear Judge (not installed), Forever Leveling BiS (not installed)"
local PAWN_OFF_TEXT = "Pawn's bag upgrade advisor is off, so it marks no upgrades for now.\nYou can turn it on in Pawn's options."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local PAWN_HELP, PAWN_DE_HELP = "Won't suggest an item any of your upgrade addons says is an upgrade.", "Holds back gear any of your upgrade addons says is an upgrade."   -- (by design since 2.2.0-beta1: any upgrade addon that is on)   -- (by design since 2.3.0-beta1: the plain-words pass, audit #20: the two rows' help differ now)
local PROFILE_TEXT = "A profile is a saved set of settings.\nEvery character uses Default unless you pick another."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local ASSIGN_TEXT = "Assign gives this character that profile's settings.\nCopy brings another profile's settings into the one this character uses.\nDeleting a profile moves anyone using it back to Default."   -- (by design since 2.0.0-beta11: sentence breaks: each of the three sentences on a line of its own)
local SHARED_TEXT = "Characters on this profile share everything checked below.\nUncheck something to let each character keep its own."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
-- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local CODES_TEXT = "A profile code holds all of a profile's settings, including saved tabs.\nShare yours, or import one to add it as a new profile."   -- (by design since 2.0.0-beta10: sheets are called tabs: it said "including saved sheets")
local PLUGINS_TEXT = "Optional add-ons that build on BagSmith."
-- (by design since 2.5.0-beta1, Shweep: "in beta 1 also remove info about gamepad plug within plugin area": no Featured plugins caption or card; the companion is retired)
local NO_PLUGINS_TEXT = "No plugins installed yet."   -- (it went on to say what plugins are; the page's opening line says that now)
local FEATURED_TITLE = "BagSmith Gamepad: coming soon"
local FEATURED_TEXT = "Browse your bags from a gamepad or controller: friendly and easy to use, just like with a keyboard and mouse. It's in alpha testing now; when it reaches beta we'll be looking for testers. Interested? Join the Discord."
-- (by design since 2.0.0-beta31, the 2.1.0 list folded into 2.0: a callout says what plugins can do, before Build a
-- plugin, and Build a plugin says where the guide is: the docs folder on GitHub; "docs/plugins" was a folder of the
-- private repository)
local BUILD_TEXT = "Want to build on BagSmith?\nThe guide and a starter plugin are in the docs folder on GitHub."   -- (by design since 2.0.0-beta11: sentence breaks: the second sentence starts a new line)
local WHAT_TEXTS = { "T: Add marks to your item icons, like an upgrade arrow or a badge.", "T: Add a column of their own to List view.", "T: Bring auction prices from another addon.", "T: Add their own options on this page, and their own /bs commands." }
local ADVANCED_TEXT = "For when something looks wrong, or you want to start over."
local RESET_TEXT = "Puts every setting in this profile back the way BagSmith came, including columns, tabs and colors."   -- (by design since 2.0.0-beta10: sheets are called tabs: it said "including columns, sheets, and colors")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 8 #3)

-- ---- the six pages as outlines: what stands on each, folded, on a fresh profile with no other addon and no plugin
local G_BAG = "[x] replaceBlizzardBags: " .. BAG_NAME .. " // " .. BAG_HELP
local G_MINIMAP = "[x] minimap: Show Minimap Button (i) " .. MINIMAP_HELP
local G_FADE = "[ ] minimapFade: Fade Minimap Button (i) " .. FADE_HELP
local G_TOP = { "<General>", "T: " .. GENERAL_TEXT, G_BAG, G_MINIMAP, G_FADE, "(More)" }
local G_TIPS = { "[x] tipInventory: Show Inventory in Item Tooltips // " .. TIP_INV_HELP, "[x] tipAHPrice: Show AH Price in Item Tooltips // " .. TIP_AH_HELP, "[x] helpTips: Show Help Tooltips // " .. HELP_TIPS_HELP }
local BTN_HELP = "Hides the 'Blizzard's Bags' button at the top right of your bags."   -- (by design since 2.6.1-beta2: Shweep, "the setting description is hard to understand for this")   -- (by design since 2.6.1-beta1: Hide the Blizzard's Bags Button, a third row in Blizzard's Interface; core_2_6_1_beta1_tests.lua)
local G_BLIZZ = { "[x] replaceBank: Replace the Bank Window // " .. BANK_HELP, "[ ] hideBlizzBagBar: Hide Blizzard's Bag Bar // " .. BAR_HELP, "[ ] hideBlizzBagsBtn: Hide the Blizzard's Bags Button // " .. BTN_HELP }
local G_NOTICES = { "[ ] quiet: Hide the Login Message // " .. QUIET_HELP, "[x] whatsNew: Show What's New After Updates // " .. WHATSNEW_HELP }
local G_M1, G_M2, G_M3 = "Tooltips = All three on", "Blizzard's Interface = Bank window replaced, bag bar shown", "Notices = Login message on, What's New on"
local KEY_ROWS = { "key BAGSMITH_MARKJUNK: Mark as Junk = Not Set", "key BAGSMITH_FAVORITE: Favorite Item = Not Set", "key BAGSMITH_CURRENCYITEM: Track as Currency = Not Set",
	"key BAGSMITH_MOVESECTION: Move to Section = Not Set", "key BAGSMITH_TRAVEL: Toggle Travel Mode = Not Set", "key BAGSMITH_CURRENCY: Toggle Currency Drawer = Not Set",
	"key CLICK BagSmithDisenchantButton:LeftButton: Disenchant Next Item = Not Set", "key BAGSMITH_CONFIRMKEY: Confirm Prompts (hold) = Not Set" }
local A_M1, A_M2, A_M3 = "Auction Prices = No price addon installed", "Gear Upgrades = No upgrade addon installed", "ItemTree = Not installed"   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
-- (by design since 2.0.0-beta31: the Works with line names TradeSkillMaster too)
local A_PRICES = { "T: " .. PRICES_TEXT, "T: Works with: Auctionator (not installed), Blackthornes Tradeskills (not installed), TradeSkillMaster (not installed)" }
local A_TREE = { "T: " .. TREE_TEXT }
local A_PAWN = { "T: " .. PAWN_TEXT, "T: " .. UPG_WORKS_NONE }   -- (the Gear Upgrades card, nothing installed)
local P_TOP = { "<Profile>", "T: " .. PROFILE_TEXT, "T: This character uses: Default", "[____] [Create Profile]", "T: " .. ASSIGN_TEXT, "{Default  (this character) }", "(More)" }
local P_M1, P_M2 = "Shared Between Characters = 3 of 7 shared", "Profile Codes = Share yours, or import one"
local P_SHARED = { "T: " .. SHARED_TEXT, "[ ] shareFavorites: Favorites // The items you've starred.",
	"[x] shareSections: Custom Sections // Your own sections, and the items you've moved from one section to another.",
	"[ ] sharePinnedSections: Pinned Sections // Which sections are pinned to the top.",
	"[x] shareSectionOrder: Section Order and Hidden Sections // The order of your sections, and the ones you've hidden.",
	"[ ] shareCurrencies: Custom Currencies // The items you track as currencies.",
	"[ ] sharePinnedCurrencies: Pinned Currencies // The currencies pinned to the footer, and the ones you've unpinned.",
	-- (by design since 2.0.0-beta10: sheets are called tabs: the profile part "Custom Sheets" is "Custom Tabs", with a new
	-- help line; it was "Your saved sheets for the bags and the bank, and the order of the tabs." Its key is unchanged.)
	"[x] shareSheets: Custom Tabs // The tabs you saved for the bags and the bank, and the order of all your tabs." }
local P_CODES = { "T: " .. CODES_TEXT, "[Share This Profile]", "[Import Profile]" }
local V_TOP = { "<Advanced>", "T: " .. ADVANCED_TEXT, "[ ] debug: Debug Messages in Chat", "(More)" }
local V_M1, V_M2 = "Troubleshooting Commands = /bs check, /bs errors, /bs dump", "Reset = Puts this profile back the way BagSmith came"
local V_CMDS = { "$ /bs check : Shows what loaded and what didn't", "$ /bs errors : Lists errors from this session", "$ /bs dump : Lists every item with its category" }
local V_RESET = { "T: " .. RESET_TEXT, "[Reset to Defaults]" }
-- a page's folded cards, the one named open with its rows under its line
local function folded(open, ...)
	local t = {}
	local cards = { ... }
	for _, c in ipairs(cards) do
		local title = c[1]:match("^(.-) = ")
		t[#t + 1] = (title == open and "- " or "+ ") .. c[1]
		if title == open then for _, s in ipairs(c[2]) do t[#t + 1] = s end end
	end
	return t
end
local function generalPage(open) return L(G_TOP, folded(open, { G_M1, G_TIPS }, { G_M2, G_BLIZZ }, { G_M3, G_NOTICES })) end
local function addonsPage(open) return L("<Addon Sources>", "T: " .. ADDONS_TEXT, folded(open, { A_M1, A_PRICES }, { A_M2, A_PAWN }, { A_M3, A_TREE })) end
local function profilePage(open) return L(P_TOP, folded(open, { P_M1, P_SHARED }, { P_M2, P_CODES })) end
local function advancedPage(open) return L(V_TOP, folded(open, { V_M1, V_CMDS }, { V_M2, V_RESET })) end
local KEYS_PAGE = L("<Keybindings>", "T: " .. KEYS_TEXT, KEY_ROWS, "(i) Item Menu", "T: " .. MENU_TEXT)
local PLUGINS_PAGE = L("<Plugins>", "T: " .. PLUGINS_TEXT, "T: " .. NO_PLUGINS_TEXT, "(i) What plugins can do", WHAT_TEXTS, "(i) Build a plugin", "T: " .. BUILD_TEXT)
-- each page: its name in the list, its icon's file, its opening line, how many plain cards, its caption, its folded
-- cards with what a fresh profile's say, its callouts, the settings that show while it is folded, and all of it
local SIX = {
	{ page = "general", name = "General", icon = "ui-set-general.tga", text = GENERAL_TEXT, cards = 1, caption = "More", mores = G_M1 .. " | " .. G_M2 .. " | " .. G_M3, notes = "",
		keys = "minimap,minimapFade,replaceBlizzardBags", all = generalPage() },
	{ page = "keys", name = "Keybindings", icon = "ui-set-keys.tga", text = KEYS_TEXT, cards = 1, caption = "", mores = "", notes = "Item Menu", keys = "", all = KEYS_PAGE },
	{ page = "addons", name = "Addon Sources", icon = "ui-set-addons.tga", text = ADDONS_TEXT, cards = 0, caption = "", mores = A_M1 .. " | " .. A_M2 .. " | " .. A_M3, notes = "", keys = "", all = addonsPage() },
	{ page = "profile", name = "Profile", icon = "ui-set-profile.tga", text = PROFILE_TEXT, cards = 1, caption = "More", mores = P_M1 .. " | " .. P_M2, notes = "", keys = "", all = profilePage() },
	{ page = "plugins", name = "Plugins", icon = "ui-set-plugins.tga", text = PLUGINS_TEXT, cards = 1, caption = "", mores = "", notes = "What plugins can do|Build a plugin", keys = "", all = PLUGINS_PAGE },
	{ page = "advanced", name = "Advanced", icon = "ui-set-advanced.tga", text = ADVANCED_TEXT, cards = 1, caption = "More", mores = V_M1 .. " | " .. V_M2, notes = "", keys = "debug", all = advancedPage() },
}

------------------------------------------------------------------------
-- 1. The six pages, folded, on a fresh profile: title, line, plain card, caption, folded cards, callouts
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	local ar, ag, ab = n.Skins:Accent()
	local hr, hg, hb = n.Skins:Color("heading")
	local mr, mg, mb = n.Skins:Color("muted")
	local lr, lg, lb = n.Skins:Color("line")
	-- a card's own wash, in either look
	local function wash(f) local c = f.fill.color; if skin == "classic" then return c[1] == 0 and c[2] == 0 and c[3] == 0 and c[4] == 0.18 end return c[1] == 1 and c[2] == 1 and c[3] == 1 and c[4] == 0.025 end
	local function edged(f) for i = 1, 4 do if not (same(f.edge[i].color, lr, lg, lb) and f.edge[i].color[4] == 0.7) then return false end end return true end
	go(P, M, "columns")
	check(shown(P, "pagetitle")[1].viewTag and shown(P, "pagetitle")[1].viewTag:IsShown(), skin .. ": (Columns' title wears a tag; the six pages below are opened after it)")
	for _, S in ipairs(SIX) do
		local W = skin .. ": " .. S.name .. ": "
		go(P, M, S.page)
		local t, line = shown(P, "pagetitle"), shown(P, "text")[1]
		check(#t == 1 and t[1].page == S.page and t[1].text.text == S.name and t[1].icon:IsShown() and t[1].icon.texture == MEDIA .. S.icon and t[1].icon.texture == P.PAGE_ICON[S.page]
			and same(t[1].icon.color, ar, ag, ab) and t[1].icon.color[4] == 1 and same(t[1].text.textColor, hr, hg, hb) and top(t[1]) == 4 and left(t[1]) == 0,
			W .. "exactly one title, its name with its icon in the accent at full strength")
		check(not (t[1].viewTag and t[1].viewTag:IsShown()), W .. "its title wears no view tag")
		check(#shown(P, "head") == 0 and #shown(P, "ptitle") == 0 and #shown(P, "sub") == 0, W .. "no heading anywhere on the page")
		check(line and line.text.text == S.text and top(line) == top(t[1]) + 18 and left(line) == 0 and line:GetWidth() == 513 and same(line.text.textColor, mr, mg, mb),
			W .. "it opens with one quiet line, the page's full width, 18 under the title's top: " .. tostring(line and line.text.text))
		-- (by design since 2.0.0-beta31: Plugins has two callouts, so a box for each callout named)
		local _, boxes = S.notes:gsub("[^|]+", "")
		check(#shown(P, "card") == S.cards and captions(P) == S.caption and notes(P) == S.notes and #shown(P, "notebox") == boxes,
			W .. S.cards .. " plain card(s), its caption (" .. S.caption .. ") and its callout (" .. S.notes .. "): " .. #shown(P, "card") .. ", " .. captions(P) .. ", " .. notes(P))
		check(mores(P) == S.mores and openOnes(P) == "", W .. "its folded cards in order, each saying what it holds, all closed: " .. mores(P))
		check(keyList(P) == S.keys, W .. "only the plain card's settings are on the page while it is folded: " .. keyList(P))
		check(outline(P) == S.all, W .. "the whole page, top to bottom, word for word" .. parts(outline(P), S.all))
		-- every folded card: the page's own, 30 tall, the full width, its name bright and its line quiet, arrow right
		local ok, prev = true, nil
		for _, m in ipairs(shown(P, "more")) do
			if not (m.key == S.page .. "/" .. m.title and m:GetHeight() == 30 and m:GetWidth() == 513 and left(m) == 0 and m.text.text == m.title and m.sum.text == m.summary
				and same(m.text.textColor, hr, hg, hb) and same(m.sum.textColor, mr, mg, mb) and m.arrow.texture == MEDIA .. "ui-chev-right.tga" and wash(m) and edged(m)
				and (prev == nil or top(m) == top(prev) + 36)) then ok = false end
			prev = m
		end
		check(ok, W .. "each folded card is one line 30 tall and 6 from the next, the page's full width, its name bright, what it holds quiet, its arrow pointing right")
		-- the plain cards wear the look's wash and its line color
		ok = true
		for _, c in ipairs(shown(P, "card")) do if not (wash(c) and edged(c) and left(c) == 0 and c:GetWidth() == 513 and c.bar == nil and c.wash == nil) then ok = false end end
		check(ok, W .. "its plain card is the look's own wash, edged in the line color, with no accent bar")
		check((n.errors or 0) == 0, W .. "no errors")
	end

	-- General: the line, the card straight under it with its three switches, More, three folded cards
	go(P, M, "general")
	local line, cardF, cap = shown(P, "text")[1], shown(P, "card")[1], shown(P, "caption")[1]
	local bag, mini, fade = row(P, "check", "replaceBlizzardBags"), row(P, "check", "minimap"), row(P, "check", "minimapFade")
	check(bottom(line) == top(cardF) and top(bag) == top(cardF) + 6 and top(mini) == bottom(bag) and top(fade) == bottom(mini) and bottom(cardF) == bottom(fade) + 6 and left(bag) == 10 and bag:GetWidth() == 493 and left(mini) == 10 and left(fade) == 10,
		skin .. ": General: the card starts where the line ends, and holds the three switches one under the other, none indented")
	check(bag.help:IsShown() and bag.help.text == BAG_HELP and not (bag.info and bag.info:IsShown()), skin .. ": General: the bag key's switch keeps its help under its name")
	check(not mini.help:IsShown() and mini.info and mini.info:IsShown() and mini.info.title == "Show Minimap Button" and #mini.info.lines == 1 and mini.info.lines[1] == MINIMAP_HELP
		and mini.info.points[1][1] == "LEFT" and mini.info.points[1][2] == mini.text and mini.info.points[1][4] == #"Show Minimap Button" * 6 + 6,
		skin .. ": General: Show Minimap Button's help is behind an (i) right after its name")
	check(not fade.help:IsShown() and fade.info and fade.info:IsShown() and fade.info.title == "Fade Minimap Button" and #fade.info.lines == 1 and fade.info.lines[1] == FADE_HELP and fade:GetHeight() == 28 and mini:GetHeight() == 28,
		skin .. ": General: so is Fade Minimap Button's, and both rows are one line tall")
	check(cap.label == "More" and cap.text.text == "More" and same(cap.text.textColor, mr, mg, mb) and top(cap) == bottom(cardF) + 8 and top(more(P, "Tooltips")) == top(cap) + 22 and #shown(P, "sep") == 2,
		skin .. ": General: a quiet More 8 under the card, the first folded card 22 under that, and a hairline between the card's rows")
	check(P.frame.child:GetHeight() == bottom(more(P, "Notices")) + 6 + 10, skin .. ": General: the page ends under the last folded card")

	-- Keybindings: the keys on the plain card, then the callout
	go(P, M, "keys")
	line, cardF = shown(P, "text")[1], shown(P, "card")[1]
	local binds = shown(P, "bind")
	local nt, box = note(P, "Item Menu"), shown(P, "notebox")[1]
	local inner = shown(P, "text")[2]
	check(#binds == 8 and bottom(line) == top(cardF) and top(binds[1]) == top(cardF) + 6 and left(binds[1]) == 10 and binds[1]:GetWidth() == 493 and bottom(cardF) == top(binds[8]) + 40 + 6 and #shown(P, "sep") == 7,
		skin .. ": Keybindings: the card starts where the line ends and holds the eight key rows, a hairline between each")
	check(nt and box and top(nt) == bottom(cardF) + 8 and top(box) == top(nt) and left(nt) == 0 and left(box) == 0 and nt:GetWidth() == 513 and box:GetWidth() == 513 and nt:GetHeight() == 30 and P.NOTE_H == 30,
		skin .. ": Keybindings: the callout stands 8 under the card, its box starting at its title's top, the page's full width")
	check(nt.title == "Item Menu" and nt.text.text == "Item Menu" and nt.text.fontObject == "GameFontNormal" and same(nt.text.textColor, hr, hg, hb) and nt.icon.texture == MEDIA .. "ui-info.tga"
		and same(nt.icon.color, ar, ag, ab) and nt.icon.color[4] == 1 and nt.icon.w == 14 and nt.icon.h == 14 and nt.icon.points[1][1] == "LEFT" and nt.icon.points[1][2] == 13
		and nt.text.points[1][1] == "LEFT" and nt.text.points[1][2] == nt.icon and nt.text.points[1][3] == "RIGHT" and nt.text.points[1][4] == 7,
		skin .. ": Keybindings: the callout's title is an (i) in the accent at full strength and its name in the heading color, 13 in")
	check(nt.kind == "Frame" and nt:GetScript("OnClick") == nil and nt.open == nil and nt.arrow == nil, skin .. ": Keybindings: the callout's title is not a button: nothing to press, nothing to fold")
	check(box.bar and box.wash and same(box.bar.color, ar, ag, ab) and box.bar.color[4] == 0.9 and same(box.wash.color, ar, ag, ab) and box.wash.color[4] == 0.05 and P.NOTE_WASH == 0.05 and P.NOTE_BAR == 3
		and box.bar.points[1][1] == "TOPLEFT" and box.bar.points[2][1] == "BOTTOMLEFT" and box.bar.layer == "ARTWORK" and box.wash.layer == "BACKGROUND" and box.wash.sublayer == 1 and wash(box) and edged(box),
		skin .. ": Keybindings: the callout's box has the accent down its left edge and faintly over the card's own wash")
	check(inner.text.text == MENU_TEXT and top(inner) == top(nt) + 26 and left(inner) == 13 and inner:GetWidth() == 490 and inside(box, inner) and bottom(box) == bottom(inner) + 6 and same(inner.text.textColor, mr, mg, mb),
		skin .. ": Keybindings: its text starts 26 under the title's top, 13 in (past the bar), and the box ends 6 under it")
	check(#shown(P, "text") == 2 and P.frame.child:GetHeight() == bottom(box) + 8 + 10, skin .. ": Keybindings: one text in the callout, and the page ends under its box")
	for _, c in ipairs(shown(P, "card")) do check(c ~= box, skin .. ": Keybindings: (the callout's box is not one of the page's cards)") end

	-- Addon Sources: no plain card, no caption: the three folded cards straight under the line
	go(P, M, "addons")
	line = shown(P, "text")[1]
	local m1, m2, m3 = more(P, "Auction Prices"), more(P, "Gear Upgrades"), more(P, "ItemTree")   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	check(m1 and m2 and m3 and top(m1) == bottom(line) and top(m2) == top(m1) + 36 and top(m3) == top(m2) + 36 and #shown(P, "text") == 1 and #shown(P, "sep") == 0,
		skin .. ": Addon Sources: the three folded cards stand straight under the line, with no card, caption or text between")
	check(P.frame.child:GetHeight() == bottom(m3) + 6 + 10, skin .. ": Addon Sources: the page ends under ItemTree's card")

	-- Profile: the line, the card with which profile, the Create Profile row, the text and the list; More; two cards
	go(P, M, "profile")
	line, cardF, cap = shown(P, "text")[1], shown(P, "card")[1], shown(P, "caption")[1]
	local uses, how, ed, lst = shown(P, "text")[2], shown(P, "text")[3], shown(P, "edit")[1], shown(P, "profiles")[1]
	check(bottom(line) == top(cardF) and top(uses) == top(cardF) + 6 and left(uses) == 10 and uses:GetWidth() == 493 and top(ed) == bottom(uses) and top(how) == top(ed) + 36 and top(lst) == bottom(how) and left(lst) == 10 and lst:GetWidth() == 493,
		skin .. ": Profile: on the card, in order: which profile this character uses, the Create Profile row, what Assign, Copy and Delete do, the list")
	check(uses.text.text == "This character uses: Default" and how.text.text == ASSIGN_TEXT and ed.go.label.text == "Create Profile" and ed.box ~= nil and #shown(P, "text") == 3 and #shown(P, "edit") == 1 and #shown(P, "profiles") == 1,
		skin .. ": Profile: each of them once, in those words")
	check(bottom(cardF) == top(lst) + 30 + 10 + 6 and top(cap) == bottom(cardF) + 8 and cap.label == "More" and top(more(P, "Shared Between Characters")) == top(cap) + 22 and #shown(P, "sep") == 3,
		skin .. ": Profile: the card ends under the list's one row, then a quiet More and the folded cards")
	check(P.frame.sub.text == "Profile: Default" and P.frame.child:GetHeight() == bottom(more(P, "Profile Codes")) + 6 + 10, skin .. ": Profile: the header still names the profile, and the page ends under Profile Codes")

	-- Plugins: the installed plugins' card, Featured and its card, the callout
	go(P, M, "plugins")
	line, cap = shown(P, "text")[1], shown(P, "caption")[1]
	local c1, c2 = shown(P, "card")[1], shown(P, "card")[2]
	local none, feat = shown(P, "text")[2], shown(P, "feat")[1]
	-- (by design since 2.0.0-beta31: two callouts, What plugins can do with its four texts, then Build a plugin)
	local wt, wbox = note(P, "What plugins can do"), shown(P, "notebox")[1]
	nt, box = note(P, "Build a plugin"), shown(P, "notebox")[2]
	inner = shown(P, "text")[7]
	check(bottom(line) == top(c1) and top(none) == top(c1) + 6 and left(none) == 10 and none.text.text == NO_PLUGINS_TEXT and bottom(c1) == bottom(none) + 6 and #shown(P, "plug") == 0 and #shown(P, "pnotice") == 0,
		skin .. ": Plugins: the first card says no plugins are installed, and holds nothing else")
	-- (by design since 2.5.0-beta1, Shweep: "in beta 1 also remove info about gamepad plug within plugin area": no Featured plugins caption or card; the companion is retired)
	check(cap == nil and c2 == nil and feat == nil and #shown(P, "feat") == 0, skin .. ": Plugins: no Featured caption, no featured card")
	check(wt and top(wt) == bottom(c1) + 8 and top(wbox) == top(wt) and wt.text.text == "What plugins can do" and wt.icon.texture == MEDIA .. "ui-info.tga" and same(wt.icon.color, ar, ag, ab) and wt.icon.color[4] == 1
		and same(wbox.bar.color, ar, ag, ab) and wbox.bar.color[4] == 0.9 and same(wbox.wash.color, ar, ag, ab) and wbox.wash.color[4] == 0.05 and wash(wbox) and edged(wbox),
		skin .. ": Plugins: the callout What plugins can do under the first card, with its (i), its bar and its faint accent")
	local four, even = {}, true
	for i = 3, 6 do
		local t = shown(P, "text")[i]
		four[#four + 1] = "T: " .. t.text.text
		if not (inside(wbox, t) and left(t) == 13 and t:GetWidth() == 490 and (i == 3 and top(t) == top(wt) + 26 or i > 3 and top(t) == bottom(shown(P, "text")[i - 1]))) then even = false end
	end
	check(table.concat(four, "|") == table.concat(WHAT_TEXTS, "|") and even and bottom(wbox) == bottom(shown(P, "text")[6]) + 6,
		skin .. ": Plugins: its four texts inside its box, one under another: " .. table.concat(four, "|"))
	check(nt and top(nt) == bottom(wbox) + 8 and top(box) == top(nt) and nt.title == "Build a plugin" and nt.text.text == "Build a plugin" and nt.icon.texture == MEDIA .. "ui-info.tga" and same(nt.icon.color, ar, ag, ab) and nt.icon.color[4] == 1
		and same(box.bar.color, ar, ag, ab) and box.bar.color[4] == 0.9 and same(box.wash.color, ar, ag, ab) and box.wash.color[4] == 0.05 and wash(box) and edged(box),
		skin .. ": Plugins: the callout Build a plugin under it, with its (i), its bar and its faint accent")
	check(inner.text.text == BUILD_TEXT and top(inner) == top(nt) + 26 and left(inner) == 13 and inner:GetWidth() == 490 and bottom(box) == bottom(inner) + 6 and #shown(P, "text") == 7 and P.frame.child:GetHeight() == bottom(box) + 8 + 10,
		skin .. ": Plugins: its one text inside the box, and the page ends under it")

	-- Advanced: the line, the card with its switch, More, two folded cards
	go(P, M, "advanced")
	line, cardF, cap = shown(P, "text")[1], shown(P, "card")[1], shown(P, "caption")[1]
	local dbg = row(P, "check", "debug")
	check(bottom(line) == top(cardF) and top(dbg) == top(cardF) + 6 and left(dbg) == 10 and dbg:GetWidth() == 493 and bottom(cardF) == bottom(dbg) + 6 and dbg.text.text == "Debug Messages in Chat" and not dbg.help:IsShown() and not (dbg.info and dbg.info:IsShown())
		and dbg.box:GetChecked() == false and #shown(P, "sep") == 0, skin .. ": Advanced: the card holds Debug Messages in Chat, off, with no help")
	check(top(cap) == bottom(cardF) + 8 and cap.label == "More" and top(more(P, "Troubleshooting Commands")) == top(cap) + 22 and P.frame.child:GetHeight() == bottom(more(P, "Reset")) + 6 + 10 and #shown(P, "cmd") == 0 and #shown(P, "btn") == 0,
		skin .. ": Advanced: a quiet More, the two folded cards, and no command or button on the page while they are folded")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. What each folded card says, in every state it can say
------------------------------------------------------------------------
do
	-- General's three
	local n, M, P = boot("modern")
	go(P, M, "general")
	local function line(title) local m = more(P, title); return m and m.sum.text == m.summary and m.summary or nil end
	-- Tooltips: every way its three switches can stand
	local want = { [3] = "All three on", [2] = "2 of 3 on", [1] = "1 of 3 on", [0] = "All off" }
	local TIPS = { "tipInventory", "tipAHPrice", "helpTips" }
	for mask = 0, 7 do
		local on, names = 0, {}
		for i, key in ipairs(TIPS) do
			local v = math.floor(mask / 2 ^ (i - 1)) % 2 == 1
			n:Set(key, v)
			if v then on = on + 1; names[#names + 1] = key end
		end
		M.runTimers()
		check(line("Tooltips") == want[on], "Tooltips with " .. (#names > 0 and table.concat(names, " and ") or "none") .. " on says " .. want[on] .. ": " .. tostring(line("Tooltips")))
	end
	for _, key in ipairs(TIPS) do n:Set(key, true) end
	M.runTimers()
	check(line("Tooltips") == "All three on" and not more(P, "Tooltips").open, "(all three on again, and the card was closed throughout)")
	-- Blizzard's Interface: the bank replaced or not, the bag bar shown or hidden
	check(n.Bank.supported == true and n.db.replaceBank == true and n.db.hideBlizzBagBar == false and line("Blizzard's Interface") == "Bank window replaced, bag bar shown", "Blizzard's Interface, as it comes: Bank window replaced, bag bar shown")
	n:Set("hideBlizzBagBar", true); M.runTimers()
	check(line("Blizzard's Interface") == "Bank window replaced, bag bar hidden", "the bag bar hidden: " .. tostring(line("Blizzard's Interface")))
	n:Set("replaceBank", false); M.runTimers()
	check(line("Blizzard's Interface") == "Blizzard's bank window, bag bar hidden", "and the bank left to Blizzard: " .. tostring(line("Blizzard's Interface")))
	n:Set("hideBlizzBagBar", false); M.runTimers()
	check(line("Blizzard's Interface") == "Blizzard's bank window, bag bar shown", "Blizzard's bank window with the bag bar shown: " .. tostring(line("Blizzard's Interface")))
	-- on a client that cannot replace the bank the line is about the bag bar only, whatever the bank's setting
	n.Bank.supported = false
	P:Refresh(); M.runTimers()
	check(line("Blizzard's Interface") == "Bag bar shown", "where the bank can't be replaced: Bag bar shown: " .. tostring(line("Blizzard's Interface")))
	n:Set("replaceBank", true); M.runTimers()
	check(line("Blizzard's Interface") == "Bag bar shown", "(the bank's setting does not change that)")
	n:Set("hideBlizzBagBar", true); M.runTimers()
	check(line("Blizzard's Interface") == "Bag bar hidden", "and Bag bar hidden: " .. tostring(line("Blizzard's Interface")))
	n:Set("hideBlizzBagBar", false); M.runTimers()
	n.Bank.supported = true
	P:Refresh(); M.runTimers()
	check(line("Blizzard's Interface") == "Bank window replaced, bag bar shown", "(with the bank replaceable again, the line is as it was)")
	-- Notices: the login message and What's New, each on or off
	check(n.db.quiet == false and n.db.whatsNew == true and line("Notices") == "Login message on, What's New on", "Notices, as it comes: Login message on, What's New on")
	n:Set("quiet", true); M.runTimers()
	check(line("Notices") == "Login message off, What's New on", "the login message hidden: " .. tostring(line("Notices")))
	n:Set("whatsNew", false); M.runTimers()
	check(line("Notices") == "Login message off, What's New off", "What's New off too: " .. tostring(line("Notices")))
	n:Set("quiet", false); M.runTimers()
	check(line("Notices") == "Login message on, What's New off", "the login message back: " .. tostring(line("Notices")))
	check(mores(P) == "Tooltips = All three on | Blizzard's Interface = Bank window replaced, bag bar shown | Notices = Login message on, What's New off" and openOnes(P) == "", "each line follows its own settings only, and nothing was opened: " .. mores(P))
	check((n.errors or 0) == 0, "no errors")
	-- a saved profile reads the same
	n, M, P = boot("classic", { tipAHPrice = false, replaceBank = false, hideBlizzBagBar = true, quiet = true })
	go(P, M, "general")
	check(mores(P) == "Tooltips = 2 of 3 on | Blizzard's Interface = Blizzard's bank window, bag bar hidden | Notices = Login message off, What's New on", "a saved profile's three lines say what it holds: " .. mores(P))
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Addon Sources' three: each card's line is the state its heading carried
	local function lines(o, profile)
		local n, M, P = boot("modern", profile, o)
		go(P, M, "addons")
		return mores(P), n, M, P
	end
	local got, n = lines({})
	check(got == "Auction Prices = No price addon installed | Gear Upgrades = No upgrade addon installed | ItemTree = Not installed", "nothing installed: " .. got)
	got = lines({ ah = true })
	check(got == "Auction Prices = Using Auctionator | Gear Upgrades = No upgrade addon installed | ItemTree = Not installed", "Auctionator installed: Using Auctionator: " .. got)
	got = lines({ bts = true })
	check(got == "Auction Prices = Using Blackthornes Tradeskills | Gear Upgrades = No upgrade addon installed | ItemTree = Not installed", "only Blackthornes Tradeskills installed: " .. got)
	got = lines({ ah = true, bts = true })
	check(got:find("^Auction Prices = Using Auctionator |") ~= nil, "both installed, Automatic: the first in the list, Auctionator: " .. got)
	got = lines({ ah = true, bts = true }, { priceSource = "blackthornes" })
	check(got:find("^Auction Prices = Using Blackthornes Tradeskills |") ~= nil, "both installed, Blackthornes chosen: " .. got)
	got = lines({ ah = true }, { priceSource = "blackthornes" })
	check(got:find("^Auction Prices = Using Auctionator |") ~= nil, "a chosen source that is not installed: the one BagSmith uses instead: " .. got)
	got = lines({ it = true })
	check(got == "Auction Prices = No price addon installed | Gear Upgrades = No upgrade addon installed | ItemTree = Installed", "ItemTree installed: " .. got)
	got = lines({ it = true }, { useItemTree = false })
	check(got:find("| ItemTree = Installed", 1, true) ~= nil, "(installed is what it says, whether or not its rules are on)")   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	got = lines({ pawn = true })
	check(got == "Auction Prices = No price addon installed | Gear Upgrades = Using Pawn | ItemTree = Not installed", "Pawn installed: " .. got)
	local P, M
	got, n, M, P = lines({ pawn = "off" })
	check(got == "Auction Prices = No price addon installed | Gear Upgrades = Using Pawn, arrows off | ItemTree = Not installed", "Pawn installed with its bag upgrade advisor off: " .. got)
	_G.PawnCommon.ShowBagUpgradeAdvisor = true
	P:Refresh(); M.runTimers()
	check(more(P, "Gear Upgrades").summary == "Using Pawn" and more(P, "Gear Upgrades").sum.text == "Using Pawn", "the advisor switched on in Pawn: the line follows when the page is drawn again")   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	got, n, M, P = lines({ ah = true, bts = true, it = true, pawn = true })
	check(got == "Auction Prices = Using Auctionator | Gear Upgrades = Using Pawn | ItemTree = Installed" and openOnes(P) == "" and keyList(P) == "", "everything installed, the page still folded: " .. got)
	-- every line is quiet on the page, installed or not
	local mr, mg, mb = n.Skins:Color("muted")
	local quiet = true
	for _, m in ipairs(shown(P, "more")) do if not same(m.sum.textColor, mr, mg, mb) then quiet = false end end
	check(quiet, "on the page each state is in the quiet color, as every folded card's line is")
	check((n.errors or 0) == 0, "no errors")
	tidy()
end
do
	-- Profile's Shared Between Characters: everything, some, nothing; and Advanced's two, which never change
	local n, M, P = boot("modern")
	go(P, M, "profile")
	local function line() local m = more(P, "Shared Between Characters"); return m.sum.text == m.summary and m.summary or nil end
	check(#n.PROFILE_PARTS == 7 and line() == "3 of 7 shared", "a fresh profile shares three of its seven parts: 3 of 7 shared")
	for _, part in ipairs(n.PROFILE_PARTS) do n:Set("share" .. part.key, true) end
	M.runTimers()
	check(line() == "Everything shared", "all seven shared: Everything shared: " .. tostring(line()))
	n:Set("shareSheets", false); M.runTimers()
	check(line() == "6 of 7 shared", "one unshared: 6 of 7 shared: " .. tostring(line()))
	-- (Custom Sections' own switch is left as it is throughout this set, shared: unsharing it has a set of its own,
	-- core_2_0_0_beta8_unshare_tests.lua. The other six are unshared here, and the line with nothing shared is read with
	-- the list of parts one shorter for a moment, Custom Sections out of it.)
	for _, part in ipairs(n.PROFILE_PARTS) do if part.key ~= "Sections" then n:Set("share" .. part.key, false) end end
	M.runTimers()
	check(n.db.shareSections == true and line() == "1 of 7 shared", "all but one unshared: 1 of 7 shared: " .. tostring(line()))
	local parts = n.PROFILE_PARTS
	local held
	for i, part in ipairs(parts) do if part.key == "Sections" then held = table.remove(parts, i); break end end
	P:Refresh(); M.runTimers()
	check(held ~= nil and #parts == 6 and line() == "Nothing shared", "with none of the parts it lists shared: Nothing shared: " .. tostring(line()))
	n:Set("sharePinnedSections", true); M.runTimers()
	check(line() == "1 of 6 shared", "(the line counts the parts there are: 1 of 6 shared)")
	n:Set("sharePinnedSections", false); M.runTimers()
	table.insert(parts, 2, held)
	P:Refresh(); M.runTimers()
	check(#n.PROFILE_PARTS == 7 and n.PROFILE_PARTS[2].key == "Sections" and line() == "1 of 7 shared", "(the list of parts whole again: 1 of 7 shared)")
	n:Set("shareFavorites", true); M.runTimers()
	check(line() == "2 of 7 shared", "one more shared: 2 of 7 shared: " .. tostring(line()))
	check(more(P, "Profile Codes").summary == "Share yours, or import one" and openOnes(P) == "", "Profile Codes says the same throughout, and nothing was opened")
	go(P, M, "advanced")
	check(mores(P) == "Troubleshooting Commands = /bs check, /bs errors, /bs dump | Reset = Puts this profile back the way BagSmith came", "Advanced's two lines: " .. mores(P))
	n:Set("debug", true); M.runTimers()
	check(mores(P) == "Troubleshooting Commands = /bs check, /bs errors, /bs dump | Reset = Puts this profile back the way BagSmith came" and row(P, "check", "debug").box:GetChecked() == true, "they say the same with Debug Messages on")
	check((n.errors or 0) == 0, "no errors")
	-- a saved profile
	n, M, P = boot("classic", { shareFavorites = true, shareSectionOrder = false, shareSheets = false })
	go(P, M, "profile")
	check(mores(P) == "Shared Between Characters = 2 of 7 shared | Profile Codes = Share yours, or import one", "a saved profile's line says what it shares: " .. mores(P))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. Opening each folded card: exactly its rows, one open at a time, kept when leaving and coming back
------------------------------------------------------------------------
-- each page with folded cards: the cards in order, and the page as words with a given card open
local FOLDS = {
	{ page = "general", name = "General", cards = { "Tooltips", "Blizzard's Interface", "Notices" }, rows = { 3, 3, 2 }, all = generalPage },   -- (by design since 2.6.1-beta1: Blizzard's Interface holds three rows)
	{ page = "addons", name = "Addon Sources", cards = { "Auction Prices", "Gear Upgrades", "ItemTree" }, rows = { 2, 2, 1 }, all = addonsPage },   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	{ page = "profile", name = "Profile", cards = { "Shared Between Characters", "Profile Codes" }, rows = { 8, 3 }, all = profilePage },
	{ page = "advanced", name = "Advanced", cards = { "Troubleshooting Commands", "Reset" }, rows = { 3, 2 }, all = advancedPage },
}
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin)
	local lr, lg, lb = n.Skins:Color("line")
	local db0 = ser(n.db)
	for _, F in ipairs(FOLDS) do
		go(P, M, F.page)
		local plain = #shown(P, "card")   -- the page's plain cards, before anything is opened
		for i, title in ipairs(F.cards) do
			local W = skin .. ": " .. F.name .. ": " .. title .. ": "
			local closedTop = top(more(P, title))
			click(M, more(P, title))
			local m = more(P, title)
			check(m.open == true and openOnes(P) == title and P.moreOpen[F.page .. "/" .. title] == true, W .. "a click opens it, and only it")
			check(outline(P) == F.all(title), W .. "open, the page holds exactly its rows under its line, in order, word for word" .. parts(outline(P), F.all(title)))
			check(m.arrow.texture == MEDIA .. "ui-chev-down.tga" and m.summary == F.all():match("\n%+ " .. title:gsub("%p", "%%%0") .. " = ([^\n]*)") and m.sum.text == m.summary, W .. "its arrow points down, and its line still says what it holds")
			-- its rows sit on a card that hangs from its line; the cards after it move down
			local cards = shown(P, "card")
			local hung
			for _, c in ipairs(cards) do if top(c) == bottom(m) - 1 then hung = c end end
			local firstIn, lastBottom, count = nil, 0, 0
			for _, kind in ipairs({ "text", "check", "dropdown", "cmd", "btn" }) do
				for _, w in ipairs(shown(P, kind)) do
					if hung and top(w) > top(hung) and top(w) < bottom(hung) then
						count = count + 1
						if not firstIn or top(w) < top(firstIn) then firstIn = w end
						if left(w) ~= 10 then count = -99 end
					end
				end
			end
			local c = hung and hung.fill.color or {}
			check(#cards == plain + 1 and hung ~= nil and left(hung) == 0 and hung:GetWidth() == 513 and count == F.rows[i] and firstIn and top(firstIn) == bottom(m) + 6
				and (skin == "classic" and c[1] == 0 and c[4] == 0.18 or skin == "modern" and c[1] == 1 and c[4] == 0.025) and same(hung.edge[1].color, lr, lg, lb) and hung.bar == nil,
				W .. "its " .. F.rows[i] .. " rows sit 10 in on a card in the look's own wash whose top edge is its line's bottom edge, the first of them 6 under the line (" .. count .. ")")
			local nextM = F.cards[i + 1] and more(P, F.cards[i + 1])
			check(top(m) == closedTop and (nextM == nil or top(nextM) == bottom(hung) + 8) and (nextM ~= nil or P.frame.child:GetHeight() == bottom(hung) + 8 + 10), W .. "it stays where it was, and what follows starts 8 under its card")
			-- pressed again it folds; pressed once more it is open for the next step
			click(M, more(P, title))
			check(openOnes(P) == "" and outline(P) == F.all() and #shown(P, "card") == plain and P.moreOpen[F.page .. "/" .. title] == nil, W .. "pressed again, it folds and the page is as it was" .. parts(outline(P), F.all()))
			click(M, more(P, title))
			-- another card opened folds this one
			local other = F.cards[i % #F.cards + 1]
			click(M, more(P, other))
			check(openOnes(P) == other and outline(P) == F.all(other), W .. "opening " .. other .. " folds it: one open at a time" .. parts(outline(P), F.all(other)))
			click(M, more(P, title))
			local back = openOnes(P)
			-- leaving the page and coming back, and closing Settings and opening it again
			go(P, M, "look"); go(P, M, F.page)
			check(back == title and openOnes(P) == title and outline(P) == F.all(title), W .. "opened again, and after a visit to another page, it is still open")
			P:Hide(); P:Show(); M.runTimers()
			local kept = P.page == F.page and openOnes(P) == title
			click(M, more(P, title))
			check(kept and openOnes(P) == "", W .. "and after Settings was closed and opened again; a click then folds it")
		end
		check((n.errors or 0) == 0, skin .. ": " .. F.name .. ": no errors")
	end
	-- each page keeps its own: a card left open on one page is not folded by opening one on another
	go(P, M, "general"); click(M, more(P, "Notices"))
	go(P, M, "profile"); click(M, more(P, "Profile Codes"))
	go(P, M, "advanced"); click(M, more(P, "Reset"))
	go(P, M, "addons"); click(M, more(P, "ItemTree"))
	go(P, M, "general")
	local g = openOnes(P)
	go(P, M, "profile")
	local pr = openOnes(P)
	go(P, M, "advanced")
	local ad = openOnes(P)
	go(P, M, "addons")
	check(g == "Notices" and pr == "Profile Codes" and ad == "Reset" and openOnes(P) == "ItemTree", skin .. ": a card left open on each of the four pages is still open on each: " .. g .. ", " .. pr .. ", " .. ad .. ", " .. openOnes(P))
	check(ser(n.db) == db0, skin .. ": opening and folding cards saves nothing")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- what the cards hold when the game or the other addons are different
	local n, M, P = boot("modern")
	go(P, M, "general")
	n.Bank.supported = false
	click(M, more(P, "Blizzard's Interface"))
	local want = L(G_TOP, "+ " .. G_M1, "- Blizzard's Interface = Bag bar shown", "T: " .. NO_BANK_TEXT, G_BLIZZ[2], G_BLIZZ[3], "+ " .. G_M3)
	check(outline(P) == want and row(P, "check", "replaceBank") == nil, "where the bank can't be replaced, Blizzard's Interface says so in a text and has no bank switch" .. parts(outline(P), want))
	n.Bank.supported = true
	check((n.errors or 0) == 0, "no errors")
	-- Addon Sources with everything installed
	n, M, P = boot("classic", nil, { ah = true, it = true, pawn = true })
	go(P, M, "addons")
	local top3 = { "<Addon Sources>", "T: " .. ADDONS_TEXT }
	local PRICES = { "T: " .. PRICES_TEXT, "[v] priceSource: Auction Price Source = Automatic // " .. SOURCE_HELP, "T: Works with: Auctionator (installed), Blackthornes Tradeskills (not installed), TradeSkillMaster (not installed)" }   -- (by design since 2.0.0-beta31: TradeSkillMaster too)
	local TREE = { "T: " .. TREE_TEXT, "[x] useItemTree: Section and Filter Rules // " .. RULES_HELP, "[x] makeRoomHoldItemTree: Hold Back in the Loot Helper // " .. TREE_LOOT_HELP, "[x] deHoldItemTree: Hold Back in the Disenchant Helper // " .. TREE_DE_HELP }
	local PAWN = { "T: " .. PAWN_TEXT, "[v] upgradeSource: Upgrade Source = Automatic // " .. UPG_SOURCE_HELP, "[x] makeRoomHoldPawn: Hold Back in the Loot Helper // " .. PAWN_HELP, "[ ] deHoldPawn: Hold Back in the Disenchant Helper // " .. PAWN_DE_HELP, "T: " .. UPG_WORKS_PAWN }   -- (by design since 2.3.0-beta1: the plain-words pass, audit #20)
	local function page(open) return L(top3, folded(open, { "Auction Prices = Using Auctionator", PRICES }, { "Gear Upgrades = Using Pawn", PAWN }, { "ItemTree = Installed", TREE })) end   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	check(outline(P) == page(), "everything installed, folded: three lines and none of their rows" .. parts(outline(P), page()))
	for _, title in ipairs({ "Auction Prices", "ItemTree", "Gear Upgrades" }) do   -- (Gear Upgrades, which was Pawn's card, last, as Pawn's was)
		click(M, more(P, title))
		check(openOnes(P) == title and outline(P) == page(title), "everything installed: " .. title .. " opens to its sentence and a row per job, word for word" .. parts(outline(P), page(title)))
	end
	check(keyList(P) == "deHoldPawn,makeRoomHoldPawn,upgradeSource", "(with Gear Upgrades open, only its choice and two switches are on the page)")   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	-- the rows are plain rows: none indented, none greyed
	click(M, more(P, "ItemTree"))
	local plainRows = true
	for _, w in ipairs(shown(P, "check")) do if left(w) ~= 10 or w:GetWidth() ~= 493 or not w.box:IsEnabled() then plainRows = false end end
	check(#shown(P, "check") == 3 and plainRows, "ItemTree's three switches are plain rows, none indented under another, none greyed")
	check((n.errors or 0) == 0, "no errors")
	-- a chosen price source that is not installed; Pawn with its advisor off
	n, M, P = boot("modern", { priceSource = "blackthornes" }, { ah = true, pawn = "off" })
	go(P, M, "addons")
	click(M, more(P, "Auction Prices"))
	local dd = row(P, "dropdown", "priceSource")
	-- (by design since 2.0.0-beta11: sentence breaks: the help's second sentence starts a new line)
	check(dd and dd.btn.label.text == "Blackthornes Tradeskills (not installed)" and dd.help.text == SOURCE_HELP .. "\nBlackthornes Tradeskills isn't installed, so BagSmith uses Auctionator." and more(P, "Auction Prices").summary == "Using Auctionator",
		"a chosen source that's gone: the row says so, and the card's line says what BagSmith uses instead")
	click(M, more(P, "Gear Upgrades"))
	want = L(top3, "+ Auction Prices = Using Auctionator", "- Gear Upgrades = Using Pawn, arrows off", "T: " .. PAWN_TEXT, PAWN[2], "T: " .. PAWN_OFF_TEXT, PAWN[3], PAWN[4], PAWN[5], "+ " .. A_M3)   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	check(outline(P) == want, "Pawn's advisor off: a text says where to turn it on, between its sentences and its rows" .. parts(outline(P), want))
	-- no price addon: no list to choose from
	n, M, P = boot("modern")
	go(P, M, "addons")
	click(M, more(P, "Auction Prices"))
	check(row(P, "dropdown", "priceSource") == nil and #shown(P, "dropdown") == 0 and said(P) == ADDONS_TEXT .. " // " .. A_PRICES[1]:sub(4) .. " // " .. A_PRICES[2]:sub(4), "with no price addon, Auction Prices has its sentence and its Works with line, and no list")
	check((n.errors or 0) == 0, "no errors")
	tidy()
end

------------------------------------------------------------------------
-- 4. Every setting saves what it saved, under its key, with its name and help
------------------------------------------------------------------------
-- what each page held before this beta: each setting's kind of row, key, name and help; info: the help is behind an (i)
local WAS = {
	{ "general", rows = {
		{ "check", "replaceBlizzardBags", BAG_NAME, BAG_HELP }, { "check", "minimap", "Show Minimap Button", MINIMAP_HELP, info = true }, { "check", "minimapFade", "Fade Minimap Button", FADE_HELP, info = true },
		{ "check", "tipInventory", "Show Inventory in Item Tooltips", TIP_INV_HELP }, { "check", "tipAHPrice", "Show AH Price in Item Tooltips", TIP_AH_HELP }, { "check", "helpTips", "Show Help Tooltips", HELP_TIPS_HELP },
		{ "check", "replaceBank", "Replace the Bank Window", BANK_HELP }, { "check", "hideBlizzBagBar", "Hide Blizzard's Bag Bar", BAR_HELP }, { "check", "hideBlizzBagsBtn", "Hide the Blizzard's Bags Button", BTN_HELP },   -- (by design since 2.6.1-beta1: one setting more than the page had)
		{ "check", "quiet", "Hide the Login Message", QUIET_HELP }, { "check", "whatsNew", "Show What's New After Updates", WHATSNEW_HELP } }, btns = "" },
	{ "keys", rows = {}, btns = "" },
	{ "addons", rows = {
		{ "dropdown", "priceSource", "Auction Price Source", SOURCE_HELP }, { "check", "useItemTree", "Section and Filter Rules", RULES_HELP },
		{ "check", "makeRoomHoldItemTree", "Hold Back in the Loot Helper", TREE_LOOT_HELP }, { "check", "deHoldItemTree", "Hold Back in the Disenchant Helper", TREE_DE_HELP },
		{ "check", "makeRoomHoldPawn", "Hold Back in the Loot Helper", PAWN_HELP }, { "check", "deHoldPawn", "Hold Back in the Disenchant Helper", PAWN_DE_HELP },
		{ "dropdown", "upgradeSource", "Upgrade Source", UPG_SOURCE_HELP } }, btns = "" },   -- (by design since 2.2.0-beta1: Gear Upgrades' Upgrade Source joins the page)   -- (by design since 2.3.0-beta1: the plain-words pass, audit #20)
	{ "profile", rows = {
		{ "check", "shareFavorites", "Favorites", "The items you've starred." }, { "check", "shareSections", "Custom Sections", "Your own sections, and the items you've moved from one section to another." },
		{ "check", "sharePinnedSections", "Pinned Sections", "Which sections are pinned to the top." }, { "check", "shareSectionOrder", "Section Order and Hidden Sections", "The order of your sections, and the ones you've hidden." },
		{ "check", "shareCurrencies", "Custom Currencies", "The items you track as currencies." }, { "check", "sharePinnedCurrencies", "Pinned Currencies", "The currencies pinned to the footer, and the ones you've unpinned." },
		-- (by design since 2.0.0-beta10: sheets are called tabs: "Custom Sheets" is "Custom Tabs", with a new help line; it
		-- was "Your saved sheets for the bags and the bank, and the order of the tabs.")
		{ "check", "shareSheets", "Custom Tabs", "The tabs you saved for the bags and the bank, and the order of all your tabs." } }, btns = "Import Profile|Share This Profile" },
	{ "plugins", rows = {}, btns = "" },
	{ "advanced", rows = { { "check", "debug", "Debug Messages in Chat", nil } }, btns = "Reset to Defaults" },
}
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin, nil, { ah = true, it = true, pawn = true })
	local db0, all0, char0 = ser(n.db), ser(BagSmithDB.profiles), ser(BagSmithCharDB)
	-- every one of the six pages, folded as it opens
	for _, S in ipairs(SIX) do go(P, M, S.page) end
	check(ser(n.db) == db0 and ser(BagSmithDB.profiles) == all0 and ser(BagSmithCharDB) == char0, skin .. ": opening the six pages saves nothing")
	openAll(P, M)
	local wrong, pages, settings = {}, 0, 0
	for _, was in ipairs(WAS) do
		local page = was[1]
		pages = pages + 1
		go(P, M, page)
		local keys = {}
		for _, r in ipairs(was.rows) do
			keys[#keys + 1] = r[2]
			settings = settings + 1
			local w = row(P, r[1], r[2])
			if not w then wrong[#wrong + 1] = page .. ": " .. r[2] .. " is missing"
			else
				if w.text.text ~= r[3] then wrong[#wrong + 1] = page .. ": " .. r[2] .. " is named " .. tostring(w.text.text) end
				local help = w.help:IsShown() and w.help.text or nil
				local info = w.info and w.info:IsShown() and w.info.lines[1] or nil
				if r.info then
					if help ~= nil or info ~= r[4] or w.info.title ~= r[3] then wrong[#wrong + 1] = page .. ": " .. r[2] .. "'s help behind its (i) is " .. tostring(info) end
				elseif help ~= r[4] or info ~= nil then wrong[#wrong + 1] = page .. ": " .. r[2] .. "'s help is " .. tostring(help) end
			end
		end
		table.sort(keys)
		if keyList(P) ~= table.concat(keys, ",") then wrong[#wrong + 1] = page .. " shows " .. keyList(P) end
		-- each once: no key on two rows, no button twice
		local seen = {}
		for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if seen[w.key] then wrong[#wrong + 1] = page .. ": " .. tostring(w.key) .. " twice" end; seen[w.key] = true end end
		local labels = {}
		for _, b in ipairs(shown(P, "btn")) do if labels[b.label.text] then wrong[#wrong + 1] = page .. ": " .. b.label.text .. " twice" end; labels[b.label.text] = true end
		if btns(P) ~= was.btns then wrong[#wrong + 1] = page .. "'s buttons are " .. btns(P) end
		if #shown(P, "head") ~= 0 then wrong[#wrong + 1] = page .. " has a heading" end
	end
	check(pages == 6 and settings == 26 and #wrong == 0, skin .. ": with every card open, each of the six pages holds every setting and button it had, under its key, with its name and help, once, and nothing else (" .. table.concat(wrong, "; ") .. ")")   -- (by design since 2.2.0-beta1: 25 settings, Upgrade Source added)   -- (by design since 2.6.1-beta1: 26 settings: Hide the Blizzard's Bags Button on General)
	check(ser(n.db) == db0 and ser(BagSmithDB.profiles) == all0 and ser(BagSmithCharDB) == char0, skin .. ": and with every card open, still nothing saved")
	check((n.errors or 0) == 0, skin .. ": no errors")
	tidy()
end
do
	-- each switch, ticked the other way and back: its own setting changes, and no other
	local n, M, P = boot("modern", nil, { ah = true, bts = true, it = true, pawn = true })
	openAll(P, M)
	local said0 = heard(n)
	local count = 0
	for _, was in ipairs(WAS) do
		go(P, M, was[1])
		for _, r in ipairs(was.rows) do
			if r[1] == "check" and r[2] ~= "shareSections" then   -- (Custom Sections' own switch is left as it is in this set: unsharing it has a set of its own)
				local key = r[2]
				count = count + 1
				local before, s0 = n.db[key], snap(n.db)
				local at = #said0
				local shows = type(before) == "boolean" and row(P, "check", key).box:GetChecked() == before and row(P, "check", key).box:IsEnabled()
				tick(M, row(P, "check", key), not before)
				local changed, heardOf = differ(s0, snap(n.db)), told(said0, at)
				check(shows and n.db[key] == (not before) and changed == key and heardOf == key and row(P, "check", key).box:GetChecked() == (not before),
					key .. ": its box shows what is saved; ticked the other way, that setting changes and no other, and BagSmith is told about it (changed: " .. changed .. "; told: " .. heardOf .. ")")
				tick(M, row(P, "check", key), before)
				check(n.db[key] == before and differ(s0, snap(n.db)) == "" and row(P, "check", key).box:GetChecked() == before and (n.errors or 0) == 0, key .. ": and ticked back, everything is as it was")
			end
		end
	end
	check(count == 23, "(23 of the 24 switches of the six pages: all but Custom Sections' share)")   -- (by design since 2.6.1-beta1: one switch more, Hide the Blizzard's Bags Button)
	go(P, M, "profile")
	local cs = row(P, "check", "shareSections")
	check(cs and cs.box:GetChecked() == true and cs.box:IsEnabled() and n.db.shareSections == true and cs.text.text == "Custom Sections", "Custom Sections' share shows what is saved, on, and can be ticked")
	-- the folded cards' lines follow a tick made inside them
	go(P, M, "general")
	tick(M, row(P, "check", "helpTips"), false)
	tick(M, row(P, "check", "hideBlizzBagBar"), true)
	tick(M, row(P, "check", "whatsNew"), false)
	check(mores(P) == "Tooltips = 2 of 3 on | Blizzard's Interface = Bank window replaced, bag bar hidden | Notices = Login message on, What's New off", "General: a tick inside a card changes that card's line at once: " .. mores(P))
	go(P, M, "profile")
	tick(M, row(P, "check", "shareFavorites"), true)
	check(more(P, "Shared Between Characters").summary == "4 of 7 shared" and n.db.shareFavorites == true, "Profile: sharing Favorites makes it 4 of 7 shared")
	tick(M, row(P, "check", "shareFavorites"), false)
	-- the list of price addons
	go(P, M, "addons")
	local dd = row(P, "dropdown", "priceSource")
	local menu
	local realMenu = n.ShowMenu
	n.ShowMenu = function(items) menu = items end
	click(M, dd.btn)
	local t = {}
	for i, item in ipairs(menu or {}) do t[i] = item.text .. (item.disabled and " (can't be picked)" or "") .. (item.checked and " *" or "") end
	-- (by design since 2.0.0-beta31: TradeSkillMaster is the third, marked here since it isn't installed)
	check(table.concat(t, " | ") == "Automatic * | Auctionator | Blackthornes Tradeskills | TradeSkillMaster (not installed) (can't be picked)", "Auction Price Source lists Automatic and every price addon: " .. table.concat(t, " | "))
	local s0 = snap(n.db)
	menu[3].onClick(); M.runTimers()
	check(n.db.priceSource == "blackthornes" and differ(s0, snap(n.db)) == "priceSource" and row(P, "dropdown", "priceSource").btn.label.text == "Blackthornes Tradeskills" and more(P, "Auction Prices").summary == "Using Blackthornes Tradeskills"
		and row(P, "dropdown", "priceSource").help.text == SOURCE_HELP, "picking Blackthornes Tradeskills saves it, and the row and the card's line say so, the help as it was")
	click(M, row(P, "dropdown", "priceSource").btn)
	menu[2].onClick(); M.runTimers()
	check(n.db.priceSource == "auctionator" and more(P, "Auction Prices").summary == "Using Auctionator", "picking Auctionator saves that")
	click(M, row(P, "dropdown", "priceSource").btn)
	menu[1].onClick(); M.runTimers()
	check(n.db.priceSource == "auto" and row(P, "dropdown", "priceSource").btn.label.text == "Automatic", "and Automatic again")
	n.ShowMenu = realMenu
	check((n.errors or 0) == 0, "no errors")
	-- with one price addon only, the other is listed, marked, and can't be picked
	n, M, P = boot("classic", nil, { ah = true })
	go(P, M, "addons")
	click(M, more(P, "Auction Prices"))
	menu = nil
	realMenu = n.ShowMenu
	n.ShowMenu = function(items) menu = items end
	click(M, row(P, "dropdown", "priceSource").btn)
	t = {}
	for i, item in ipairs(menu or {}) do t[i] = item.text .. (item.disabled and " (can't be picked)" or "") .. (item.checked and " *" or "") end
	-- (by design since 2.0.0-beta31: TradeSkillMaster too)
	check(table.concat(t, " | ") == "Automatic * | Auctionator | Blackthornes Tradeskills (not installed) (can't be picked) | TradeSkillMaster (not installed) (can't be picked)", "with Auctionator alone, the list marks the price addon you don't have, and it can't be picked: " .. table.concat(t, " | "))
	n.ShowMenu = realMenu
	check((n.errors or 0) == 0, "no errors")
	tidy()
end
do
	-- the bag key's switch takes its name and help from the game's keys
	local binds = { B = "TOGGLEBACKPACK" }
	local n, M, P = boot("modern", nil, { binds = binds })
	go(P, M, "general")
	local function bagRow() return row(P, "check", "replaceBlizzardBags") end
	local name, help = n.KeyBinds:BagKeyWords()
	-- (by design since 2.0.0-beta11: sentence breaks: the words the keys give are as they were, with a space; the row shows
	-- them with the second sentence on a new line, which is what BAG_HELP holds now. The same in the two checks after this.)
	check(name == "Open with the Bag Keybind (B)" and help == "Turn off to keep Blizzard's bags on B. You can still open BagSmith from the minimap button or /bs." and bagRow().text.text == name and bagRow().help.text == BAG_HELP, "the bags on B: the switch is named for B, with B in its help")
	binds.B = nil; binds["SHIFT-B"] = "OPENALLBAGS"; binds.TAB = "TOGGLEBACKPACK"
	M.fire("UPDATE_BINDINGS"); M.runTimers()
	name, help = n.KeyBinds:BagKeyWords()
	-- (by design since 2.0.0-beta11: sentence breaks: the row shows the second sentence on a new line)
	check(name == "Open with the Bag Keybind (TAB)" and help == "Turn off to keep Blizzard's bags on TAB and your other bag keys. You can still open BagSmith from the minimap button or /bs."
		and bagRow().text.text == name and bagRow().help:IsShown() and bagRow().help.text == "Turn off to keep Blizzard's bags on TAB and your other bag keys.\nYou can still open BagSmith from the minimap button or /bs.", "the bags moved to another key while the page is open: the switch follows, and says there are other keys: " .. tostring(bagRow().text.text))
	binds["SHIFT-B"] = nil; binds.TAB = nil
	M.fire("UPDATE_BINDINGS"); M.runTimers()
	name, help = n.KeyBinds:BagKeyWords()
	-- (by design since 2.0.0-beta11: sentence breaks: the row shows each of the three sentences on a line of its own; the
	-- words the keys give are as they were)
	local helpShown = "No key opens your bags right now.\nSet one in the game's Key Bindings, under Toggle Backpack or Open All Bags.\nYou can still open BagSmith from the minimap button or /bs."
	check(name == "Open with the Bag Keybind (Not Set)" and help == "No key opens your bags right now. Set one in the game's Key Bindings, under Toggle Backpack or Open All Bags. You can still open BagSmith from the minimap button or /bs."
		and bagRow().text.text == name and bagRow().help.text == helpShown, "no bag key at all: the switch says Not Set and where to set one")
	check(outline(P) == L("<General>", "T: " .. GENERAL_TEXT, "[x] replaceBlizzardBags: " .. name .. " // " .. helpShown, G_MINIMAP, G_FADE, "(More)", "+ " .. G_M1, "+ " .. G_M2, "+ " .. G_M3), "and the rest of the page is as it was")
	-- it still saves the same setting
	tick(M, bagRow(), false)
	check(n.db.replaceBlizzardBags == false and bagRow().box:GetChecked() == false, "unticked, it saves replaceBlizzardBags off whatever it is named")
	tick(M, bagRow(), true)
	check(n.db.replaceBlizzardBags == true, "and on again")
	check((n.errors or 0) == 0, "no errors")
	tidy()
end

------------------------------------------------------------------------
-- 5. Keybindings: a row for every key, and the callout's lines about the game's own Alt clicks
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local binds, saved = { ["CTRL-J"] = "BAGSMITH_MARKJUNK", B = "TOGGLEBACKPACK" }, {}
	local n, M, P = boot(skin, nil, { binds = binds, saved = saved })
	-- (a key row takes its three colors from the look itself, as it always has: in the Classic look its bright one is
	-- the look's own heading color, not the accent)
	local look = n.Skins:Current()
	local hr, hg, hb = unpack(look.heading)
	local mr, mg, mb = unpack(look.muted)
	local tr, tg, tb = unpack(look.text)
	go(P, M, "keys")
	local LIST = n.KeyBinds.LIST
	local rows, cardF = shown(P, "bind"), shown(P, "card")[1]
	local inOrder = #rows == #LIST
	for i, b in ipairs(LIST) do
		local r = rows[i]
		if not (r and r.action == b[1] and r.text.text == b[2] and top(r) == top(cardF) + 6 + (i - 1) * 40 and left(r) == 10 and r:GetWidth() == 493 and r:GetHeight() == 36 and inside(cardF, r)
			and same(r.text.textColor, tr, tg, tb) and r.set.label.text == "Set Key" and r.clear.label.text == "Clear") then inOrder = false end
	end
	check(#LIST == 8 and inOrder, skin .. ": a row for each of the eight entries of the list of keys, in its order, 40 apart on the plain card, each with Set Key and Clear")
	check(rows[1].key.text == "Ctrl-J" and same(rows[1].key.textColor, hr, hg, hb) and rows[1].clear:GetAlpha() == 1 and rows[2].key.text == "Not Set" and same(rows[2].key.textColor, mr, mg, mb) and rows[2].clear:GetAlpha() == 0.45,
		skin .. ": a key that is set shows bright with a live Clear; one that is not says Not Set, quiet, with Clear dimmed")
	check(rows[1].key.points[1][1] == "LEFT" and rows[1].key.points[1][2] == 190 and rows[1].clear.points[1][1] == "RIGHT" and rows[1].set.points[1][2] == rows[1].clear and rows[1].set.points[1][4] == -6,
		skin .. ": the key sits 190 in, Clear at the row's right end and Set Key before it")
	-- Set Key waits for a key and binds it; Clear takes it away
	local r = rows[5]
	click(M, r.set)
	local cap = n.KeyBinds.capture
	check(r.action == "BAGSMITH_TRAVEL" and r.key.text == "Press a key..." and cap and cap:IsShown(), skin .. ": Set Key on Toggle Travel Mode waits for a key")
	cap:GetScript("OnKeyDown")(cap, "K"); M.runTimers()
	rows = shown(P, "bind")
	check(binds.K == "BAGSMITH_TRAVEL" and (saved.n or 0) == 1 and not cap:IsShown() and rows[5].key.text == "K" and same(rows[5].key.textColor, hr, hg, hb) and rows[5].clear:GetAlpha() == 1, skin .. ": K pressed: it is bound and saved, and the row shows it")
	click(M, rows[5].clear)
	rows = shown(P, "bind")
	check(binds.K == nil and rows[5].key.text == "Not Set" and rows[5].clear:GetAlpha() == 0.45 and binds["CTRL-J"] == "BAGSMITH_MARKJUNK" and rows[1].key.text == "Ctrl-J", skin .. ": Clear takes it away again, and leaves the other keys alone")
	-- leaving the page stops a waiting Set Key
	click(M, rows[3].set)
	go(P, M, "general")
	check(not cap:IsShown() and binds.K == nil, skin .. ": leaving the page stops a waiting Set Key, and binds nothing")
	go(P, M, "keys")
	check(shown(P, "bind")[3].key.text == "Not Set", skin .. ": (and the row says Not Set again)")
	-- the callout: one more line for each of the game's own item clicks that is on Alt
	local function callout()
		local box, t = shown(P, "notebox")[1], {}
		for _, w in ipairs(shown(P, "text")) do if box and top(w) > top(box) and bottom(w) <= bottom(box) then t[#t + 1] = w end end
		return t, box
	end
	local inBox = callout()
	check(#inBox == 1 and inBox[1].text.text == MENU_TEXT, skin .. ": with no word from the game about its modifiers, the callout has its one text")
	_G.GetModifiedClick = function(a) if a == "DRESSUP" then return "ALT" end return "SHIFT" end
	P:Refresh(); M.runTimers()
	local box
	inBox, box = callout()
	check(#inBox == 2 and inBox[2].text.text == "In your game, Alt+Left-click also tries the item on, so that click does that too." and left(inBox[2]) == 13 and inBox[2]:GetWidth() == 490 and top(inBox[2]) == bottom(inBox[1]) and bottom(box) == bottom(inBox[2]) + 6,   -- (by design since 2.3.0-beta1: the plain-words pass, batch 8 #2 and audit #18)
		skin .. ": Dress Up on Alt: the callout says Alt+Left-click will do that too, on a second line inside its box")
	_G.GetModifiedClick = function() return "ALT" end
	P:Refresh(); M.runTimers()
	inBox = callout()
	local got = {}
	for i, w in ipairs(inBox) do got[i] = w.text.text end
	check(table.concat(got, " // ") == MENU_TEXT .. " // In your game, Alt+Left-click also links the item in chat, so that click does that too. // In your game, Alt+Left-click also tries the item on, so that click does that too."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 8 #2 and audit #18)
		.. " // In your game, Alt+Left-click also splits the stack, so that click does that too. // In your game, Alt+Left-click also expands the item, so that click does that too. // In your game, Alt+Left-click also opens the item's sockets, so that click does that too.",   -- (by design since 2.3.0-beta1: the plain-words pass, batch 8 #2 and audit #18)
		skin .. ": all five on Alt: a line for each, in the game's order: " .. table.concat(got, " // "))
	check(#shown(P, "notebox") == 1 and #shown(P, "note") == 1 and #shown(P, "card") == 1 and #shown(P, "sep") == 7 + 5 and P.frame.child:GetHeight() == bottom(shown(P, "notebox")[1]) + 8 + 10,
		skin .. ": they are all in the one callout, a hairline between each, and the page ends under it")
	_G.GetModifiedClick = function() return "CTRL" end
	P:Refresh(); M.runTimers()
	check(#callout() == 1, skin .. ": none on Alt: the one text again")
	_G.GetModifiedClick = nil
	check((n.errors or 0) == 0, skin .. ": no errors")
	tidy()
end

------------------------------------------------------------------------
-- 6. Profile: making one, the list, Assign, Copy and Delete, and the two Profile Codes buttons
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin, { sort = "quality" }, { profiles = { Alts = { sort = "name" }, Bank = { sort = "ilvl" } } })
	local hr, hg, hb = n.Skins:Color("heading")
	local tr, tg, tb = n.Skins:Color("text")
	go(P, M, "profile")
	local l = shown(P, "profiles")[1]
	check(profs(l) == "Default  (this character) |Alts ACD|Bank ACD", skin .. ": the list: Default first and marked as this character's, with nothing to press; the others with Assign, Copy and Delete: " .. profs(l))
	local d, a = prow(P, "Default"), prow(P, "Alts")
	check(same(d.text.textColor, hr, hg, hb) and same(a.text.textColor, tr, tg, tb) and a.use.label.text == "Assign" and a.copy.label.text == "Copy" and a.use.tip == "Assign this profile to this character"
		and a.copy.tip == "Copy this profile's settings into the profile you are using" and top(a) == 30 and a:GetHeight() == 30 and l:GetHeight() == 90,
		skin .. ": the profile in use is bright, the others plain, each row 30 tall with its buttons named and explained")
	check(shown(P, "text")[2].text.text == "This character uses: Default" and P.frame.sub.text == "Profile: Default" and bottom(shown(P, "card")[1]) == top(l) + 90 + 10 + 6, skin .. ": the card says which profile this character uses, and ends under the list's three rows")
	-- Assign
	click(M, a.use)
	check(n.profileName == "Alts" and n.db.sort == "name" and profs(shown(P, "profiles")[1]) == "Default AC|Alts  (this character) D|Bank ACD", skin .. ": Assign on Alts: this character uses it, and the list says so: " .. profs(shown(P, "profiles")[1]))
	check(shown(P, "text")[2].text.text == "This character uses: Alts" and P.frame.sub.text == "Profile: Alts" and BagSmithDB.profiles.Default.sort == "quality", skin .. ": the card and the header name Alts, and Default is untouched")
	-- Copy
	local before = #M.log
	click(M, prow(P, "Bank").copy)
	check(n.profileName == "Alts" and n.db.sort == "ilvl" and BagSmithDB.profiles.Alts.sort == "ilvl" and BagSmithDB.profiles.Bank.sort == "ilvl" and tostring(M.log[#M.log]):find("Copied Bank into Alts.", 1, true) ~= nil and #M.log == before + 1,
		skin .. ": Copy on Bank: Alts takes Bank's settings, and chat says so")
	-- Delete asks first, and names the profile
	click(M, prow(P, "Bank").del)
	local confirm = n.Popups.confirm
	check(confirm ~= nil and confirm:IsShown() and confirm.text.text == "Delete the profile \"Bank\"?\nCharacters using it go back to Default." and BagSmithDB.profiles.Bank ~= nil, skin .. ": Delete on Bank asks first: " .. tostring(confirm and confirm.text.text))
	click(M, confirm.no)
	check(not confirm:IsShown() and BagSmithDB.profiles.Bank ~= nil and profs(shown(P, "profiles")[1]) == "Default AC|Alts  (this character) D|Bank ACD", skin .. ": Cancel leaves it")
	click(M, prow(P, "Bank").del)
	click(M, confirm.yes)
	check(BagSmithDB.profiles.Bank == nil and profs(shown(P, "profiles")[1]) == "Default AC|Alts  (this character) D" and n.profileName == "Alts", skin .. ": Yes deletes it, and the list is two rows")
	-- deleting the profile in use moves this character back to Default
	click(M, prow(P, "Alts").del)
	click(M, confirm.yes)
	check(BagSmithDB.profiles.Alts == nil and n.profileName == "Default" and profs(shown(P, "profiles")[1]) == "Default  (this character) " and shown(P, "text")[2].text.text == "This character uses: Default",
		skin .. ": deleting the profile in use moves this character back to Default")
	-- Create Profile
	local ed = shown(P, "edit")[1]
	ed.box:SetText("Raid")
	click(M, ed.go)
	check(n.profileName == "Raid" and BagSmithDB.profiles.Raid ~= nil and n.db.sort == "quality" and profs(shown(P, "profiles")[1]) == "Default AC|Raid  (this character) D" and shown(P, "edit")[1].box:GetText() == "",
		skin .. ": Create Profile makes one from what this character sees, assigns it, and empties its box: " .. profs(shown(P, "profiles")[1]))
	check(outline(P) == L("<Profile>", "T: " .. PROFILE_TEXT, "T: This character uses: Raid", "[____] [Create Profile]", "T: " .. ASSIGN_TEXT, "{Default AC|Raid  (this character) D}", "(More)", "+ " .. P_M1, "+ " .. P_M2),
		skin .. ": the page with two profiles, word for word")
	ed = shown(P, "edit")[1]
	ed.box:SetText("  Bank Alt  ")
	ed.box:GetScript("OnEnterPressed")(ed.box); M.runTimers()
	check(n.profileName == "Bank Alt" and BagSmithDB.profiles["Bank Alt"] ~= nil, skin .. ": Enter in the box does the same, the name trimmed")
	before = #M.log
	ed = shown(P, "edit")[1]
	ed.box:SetText(string.rep("x", 33))
	click(M, ed.go)
	check(n.profileName == "Bank Alt" and tostring(M.log[#M.log]):find("Profile names must be 1 to 32 characters.", 1, true) ~= nil and #M.log == before + 1, skin .. ": a name too long makes nothing, and chat says why")
	-- Profile Codes: the two buttons open the profile code window, each its own way
	click(M, more(P, "Profile Codes"))
	local b1, b2 = btn(P, "Share This Profile"), btn(P, "Import Profile")
	check(b1 and b2 and btns(P) == "Import Profile|Share This Profile" and b1:GetWidth() == 160 and b2:GetWidth() == 160 and left(b1) == 10 and left(b2) == 10 and top(b2) == top(b1) + 30 and shown(P, "text")[4].text.text == CODES_TEXT,
		skin .. ": Profile Codes opens to its text and two buttons, one under the other, each 160 wide")
	local asked = {}
	local realShare = n.ShareWindow
	n.ShareWindow = function(mode) asked[#asked + 1] = tostring(mode) end
	click(M, b1); click(M, b2)
	n.ShareWindow = realShare
	check(table.concat(asked, ",") == "share,import", skin .. ": Share This Profile asks for the code to share, Import Profile for one to import: " .. table.concat(asked, ","))
	click(M, btn(P, "Share This Profile"))
	check(n.Popups.share and n.Popups.share:IsShown(), skin .. ": and the real button opens the profile code window")
	n.Popups.share:Hide()
	check((n.errors or 0) == 0, skin .. ": no errors")
	tidy()
end

------------------------------------------------------------------------
-- 7. Plugins: none installed, some installed, and the Gamepad plugin installed
------------------------------------------------------------------------
local function gamepad() return { name = "BagSmith_Gamepad", title = "BagSmith Gamepad", notes = "Controller browsing", meta = { ["X-BagSmith-Plugin"] = "bagsmith-gamepad", ["X-BagSmith-API"] = "1", Version = "0.1.1", Author = "BagSmith" }, loaded = false, enabled = true, deps = { "BagSmith" } } end
local function third() return { name = "Third_Thing", title = "Third Thing", notes = "Does a third thing.", meta = { ["X-BagSmith-Plugin"] = "third-thing", ["X-BagSmith-API"] = "1", Version = "1.2.3", Author = "Someone" }, loaded = true, enabled = true, deps = { "BagSmith" } } end
local RELOAD_TEXT = "Enabling or disabling a plugin here applies to Aldren only and takes effect after you reload the interface."
local THIRD_ROW = "# Third Thing // v1.2.3  |  by Someone // Status: Loaded, not registered with the BagSmith API [x]"
local GAMEPAD_ROW = "# BagSmith Gamepad // v0.1.1  |  by BagSmith  |  Official // Status: Enabled, not loaded (reload required) [x]"
-- (by design since 2.5.0-beta1, Shweep: "in beta 1 also remove info about gamepad plug within plugin area": no Featured plugins caption or card; the companion is retired)
local FEATURED = {}
-- (by design since 2.0.0-beta31: the callouts are What plugins can do, then Build a plugin)
local BUILD = { "(i) What plugins can do", WHAT_TEXTS[1], WHAT_TEXTS[2], WHAT_TEXTS[3], WHAT_TEXTS[4], "(i) Build a plugin", "T: " .. BUILD_TEXT }
for _, skin in ipairs(LOOKS) do
	-- an addon list with no plugin in it: as with no plugins at all
	local n, M, P = boot(skin, nil, { addons = { { name = "Unrelated", meta = {}, loaded = true, enabled = true } } })
	go(P, M, "plugins")
	check(outline(P) == PLUGINS_PAGE and #shown(P, "card") == 1 and captions(P) == "", skin .. ": no plugin among the installed addons: the text that says so, the callout" .. parts(outline(P), PLUGINS_PAGE))
	check((n.errors or 0) == 0, skin .. ": no errors")
	-- a plugin installed, but not the Gamepad one: its row, and Featured still there
	n, M, P = boot(skin, nil, { addons = { third() } })
	go(P, M, "plugins")
	local want = L("<Plugins>", "T: " .. PLUGINS_TEXT, "T: " .. RELOAD_TEXT, THIRD_ROW, FEATURED, BUILD)
	check(outline(P) == want, skin .. ": a plugin installed: the line about reloading and its row on the first card, then Featured, then the callout" .. parts(outline(P), want))
	local c1, c2, cap, plug, feat = shown(P, "card")[1], shown(P, "card")[2], shown(P, "caption")[1], shown(P, "plug")[1], shown(P, "feat")[1]
	-- (by design since 2.0.0-beta31: two callouts, What plugins can do, then Build a plugin last)
	local wt, wbox = note(P, "What plugins can do"), shown(P, "notebox")[1]
	local nt, box = note(P, "Build a plugin"), shown(P, "notebox")[2]
	check(#shown(P, "card") == 1 and inside(c1, plug) and inside(c1, shown(P, "text")[2]) and left(plug) == 10 and plug:GetWidth() == 493 and cap == nil and feat == nil and top(wt) == bottom(c1) + 8 and inside(wbox, shown(P, "text")[3])
		and top(nt) == bottom(wbox) + 8 and inside(box, shown(P, "text")[7]),
		skin .. ": each on its own card, in that order, the callouts last")
	-- unticking the row: one notice about reloading, above the rows
	tick(M, shown(P, "plug")[1], false)
	want = L("<Plugins>", "T: " .. PLUGINS_TEXT, "T: " .. RELOAD_TEXT, "! 1 change to plugin addons for Aldren takes effect after you reload the interface. Nothing has stopped or started yet.",
		"# Third Thing // v1.2.3  |  by Someone // Status: Disabled next reload, still loaded now  (reload required) [ ]", FEATURED, BUILD)
	check(outline(P) == want and inside(shown(P, "card")[1], shown(P, "pnotice")[1]), skin .. ": unticked, its row says so and a notice about reloading joins the first card" .. parts(outline(P), want))
	tick(M, shown(P, "plug")[1], true)
	check(#shown(P, "pnotice") == 0 and outline(P) == L("<Plugins>", "T: " .. PLUGINS_TEXT, "T: " .. RELOAD_TEXT, THIRD_ROW, FEATURED, BUILD), skin .. ": ticked back, the notice is gone")
	-- a client with no way to switch addons on and off says so instead
	_G.C_AddOns.EnableAddOn = nil
	n.API:RefreshPlugins(); P:Refresh(); M.runTimers()
	check(texts(P)[2] == "This version of the game offers no addon enable controls here: use the game's AddOns screen to enable or disable plugins. Their status is shown below." and #shown(P, "plug") == 1 and captions(P) == "",   -- (by design since 2.5.0-beta1: no Featured caption) (by design since 2.3.0-beta1: the plain-words pass, audit #20, as batch 5 #5)
		skin .. ": where the game offers no addon switches, the first card says to use the game's AddOns screen")
	check((n.errors or 0) == 0, skin .. ": no errors")
	-- the Gamepad plugin installed: its row, and no Featured caption or card
	n, M, P = boot(skin, nil, { addons = { gamepad(), third() } })
	go(P, M, "plugins")
	want = L("<Plugins>", "T: " .. PLUGINS_TEXT, "T: " .. RELOAD_TEXT, GAMEPAD_ROW, THIRD_ROW, BUILD)
	check(outline(P) == want, skin .. ": the Gamepad plugin installed: a row for each plugin, no Featured, the callout" .. parts(outline(P), want))
	c1 = shown(P, "card")[1]
	-- (by design since 2.0.0-beta31: What plugins can do straight under the card, Build a plugin under it)
	wt, wbox = note(P, "What plugins can do"), shown(P, "notebox")[1]
	nt, box = note(P, "Build a plugin"), shown(P, "notebox")[2]
	check(#shown(P, "card") == 1 and captions(P) == "" and #shown(P, "feat") == 0 and #shown(P, "plug") == 2 and top(wt) == bottom(c1) + 8 and top(wbox) == top(wt) and top(nt) == bottom(wbox) + 8 and top(box) == top(nt) and P.frame.child:GetHeight() == bottom(box) + 8 + 10,
		skin .. ": one plain card, no caption, and the callouts straight under the card")
	check((n.errors or 0) == 0, skin .. ": no errors")
	-- only the Gamepad plugin
	n, M, P = boot(skin, nil, { addons = { gamepad() } })
	go(P, M, "plugins")
	want = L("<Plugins>", "T: " .. PLUGINS_TEXT, "T: " .. RELOAD_TEXT, GAMEPAD_ROW, BUILD)
	check(outline(P) == want and captions(P) == "" and #shown(P, "card") == 1, skin .. ": only the Gamepad plugin: its row and the callout" .. parts(outline(P), want))
	check((n.errors or 0) == 0, skin .. ": no errors")
	_G.C_AddOns = nil
	tidy()
end

------------------------------------------------------------------------
-- 8. Advanced: Debug Messages, the three commands, and Reset to Defaults asking first
------------------------------------------------------------------------
for _, skin in ipairs(LOOKS) do
	local n, M, P = boot(skin, { sort = "name" }, { profiles = { Alts = { sort = "ilvl" } } })
	local hr, hg, hb = n.Skins:Color("heading")
	local mr, mg, mb = n.Skins:Color("muted")
	go(P, M, "advanced")
	click(M, more(P, "Troubleshooting Commands"))
	local cmds = shown(P, "cmd")
	local t, even = {}, #cmds == 3
	for i, c in ipairs(cmds) do
		t[i] = c.cmd.text .. " = " .. c.desc.text
		if not (same(c.cmd.textColor, hr, hg, hb) and same(c.desc.textColor, mr, mg, mb) and left(c) == 10 and c:GetHeight() == 20 and (i == 1 or top(c) == top(cmds[i - 1]) + 22)
			and c.cmd.points[1][2] == 2 and c.desc.points[1][2] == 2 + 96) then even = false end
	end
	check(table.concat(t, " | ") == "/bs check = Shows what loaded and what didn't | /bs errors = Lists errors from this session | /bs dump = Lists every item with its category",
		skin .. ": Troubleshooting Commands holds the three commands, each with what it does: " .. table.concat(t, " | "))
	check(even and #shown(P, "btn") == 0 and #shown(P, "text") == 1, skin .. ": each command bright in its own column, what it does quiet beside it, 22 apart, and nothing else on the card")
	-- Reset
	click(M, more(P, "Reset"))
	local b = btn(P, "Reset to Defaults")
	check(#shown(P, "cmd") == 0 and b and btns(P) == "Reset to Defaults" and shown(P, "text")[2].text.text == RESET_TEXT and top(b) == bottom(shown(P, "text")[2]) + 4 and left(b) == 10,
		skin .. ": Reset holds what it does and the Reset to Defaults button under it")
	n:Set("sort", "ilvl"); n:Set("debug", true); M.runTimers()
	click(M, btn(P, "Reset to Defaults"))
	local confirm = n.Popups.confirm
	check(confirm ~= nil and confirm:IsShown() and confirm.text.text == "Reset the \"Default\" profile to defaults?\nThis cannot be undone." and n.db.sort == "ilvl", skin .. ": Reset to Defaults asks first, naming the profile, and changes nothing yet: " .. tostring(confirm and confirm.text.text))
	click(M, confirm.no)
	check(not confirm:IsShown() and n.db.sort == "ilvl" and n.db.debug == true, skin .. ": Cancel leaves the profile as it is")
	click(M, btn(P, "Reset to Defaults"))
	click(M, confirm.yes)
	check(n.db.sort == "quality" and n.db.debug == false and BagSmithDB.profiles.Alts.sort == "ilvl" and n.profileName == "Default", skin .. ": Yes puts this profile back the way BagSmith came, and leaves the other profile alone")
	check(P.page == "advanced" and openOnes(P) == "Reset" and row(P, "check", "debug").box:GetChecked() == false, skin .. ": the page is still open at Reset, with Debug Messages off again")
	-- Debug Messages in Chat
	tick(M, row(P, "check", "debug"), true)
	local before = #M.log
	n:Debug("a line for testers")
	check(n.db.debug == true and #M.log == before + 1 and tostring(M.log[#M.log]):find("a line for testers", 1, true) ~= nil, skin .. ": Debug Messages in Chat ticked: debug lines go to chat")
	tick(M, row(P, "check", "debug"), false)
	n:Debug("another line")
	check(n.db.debug == false and #M.log == before + 1, skin .. ": unticked: they do not")
	check((n.errors or 0) == 0, skin .. ": no errors")
	tidy()
end

------------------------------------------------------------------------
-- 9. Search still finds every row, under the heading it had
------------------------------------------------------------------------
do   -- (what a search finds does not depend on the look: the Modern look here, and the Classic look runs the links, below)
	local n, M, P = boot("modern")
	go(P, M, "look")
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	-- General: each switch by its name and by its help, under the card it is on
	local FIND = {
		{ "open with the bag keybind", "replaceBlizzardBags", "Opening BagSmith" }, { "minimap button or /bs", "replaceBlizzardBags", "Opening BagSmith" },
		{ "show minimap button", "minimap", "Opening BagSmith" }, { "game's addon list", "minimap", "Opening BagSmith" },
		{ "fade minimap button", "minimapFade", "Opening BagSmith" }, { "point at the minimap", "minimapFade", "Opening BagSmith" },
		{ "show inventory in item tooltips", "tipInventory", "Tooltips" }, { "bags, bank and gear", "tipInventory", "Tooltips" },
		{ "show ah price in item tooltips", "tipAHPrice", "Tooltips" }, { "how old that price is", "tipAHPrice", "Tooltips" },   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #2)
		{ "show help tooltips", "helpTips", "Tooltips" }, { "columns and marks", "helpTips", "Tooltips" },
		{ "replace the bank window", "replaceBank", "Blizzard's Interface" }, { "instead of blizzard's", "replaceBank", "Blizzard's Interface" },
		{ "hide blizzard's bag bar", "hideBlizzBagBar", "Blizzard's Interface" }, { "own bag bar", "hideBlizzBagBar", "Blizzard's Interface" },   -- (by design since 2.3.0-beta1: the plain-words pass, batch 7 #3)
		{ "hide the login message", "quiet", "Notices" }, { "hello in chat", "quiet", "Notices" },
		{ "show what's new after updates", "whatsNew", "Notices" }, { "after a big update", "whatsNew", "Notices" },
	}
	local wrong = {}
	for _, f in ipairs(FIND) do
		local k = find(f[1])
		local w = row(P, "check", f[2])
		if not (k[f[2]] == "check" and w and under(P, w) == f[3] and onPage(P, w) == "General" and #shown(P, "more") == 0 and #shown(P, "caption") == 0 and #shown(P, "pagetitle") == 0 and #shown(P, "card") >= 1) then
			wrong[#wrong + 1] = f[1] .. " (" .. tostring(w and under(P, w)) .. ")"
		end
	end
	check(#FIND == 20 and #wrong == 0, "General: each of its ten switches is found by its name and by its help, under Opening BagSmith or the folded card's name as a heading (" .. table.concat(wrong, "; ") .. ")")
	local k = find("show minimap button")
	check(titles(P) == "Results:|General" and heads(P) == "Opening BagSmith" and keyList(P) == "minimap" and resultsOf(P, "General") == L("== Opening BagSmith", G_MINIMAP), "a switch alone under its heading, its help still behind its (i): " .. heads(P))
	k = find("minimap button")
	check(resultsOf(P, "General") == L("== Opening BagSmith", G_BAG, G_MINIMAP, G_FADE), "words that three switches share find the three, in the card's order" .. parts(resultsOf(P, "General"), L("== Opening BagSmith", G_BAG, G_MINIMAP, G_FADE)))
	k = find("tooltips")
	check(k.tipInventory == "check" and k.tipAHPrice == "check" and k.helpTips == "check" and under(P, row(P, "check", "helpTips")) == "Tooltips" and resultsOf(P, "General"):find(L("== Tooltips", G_TIPS), 1, true) ~= nil,
		"Tooltips, a folded card's name, finds that card whole, as a heading with its three switches")
	k = find("blizzard's interface")
	check(resultsOf(P, "General") == L("== Blizzard's Interface", G_BLIZZ) and titles(P) == "Results:|General", "Blizzard's Interface finds its card whole: " .. titles(P))
	k = find("notices")
	check(resultsOf(P, "General") == L("== Notices", G_NOTICES), "Notices finds its card whole")
	k = find("opening bagsmith")
	check(resultsOf(P, "General") == L("== Opening BagSmith", G_BAG, G_MINIMAP, G_FADE) and titles(P) == "Results:|General", "Opening BagSmith, the plain card's name, finds the card whole")
	k = find("general")
	local whole = L("== Opening BagSmith", G_BAG, G_MINIMAP, G_FADE, "== Tooltips", G_TIPS, "== Blizzard's Interface", G_BLIZZ, "== Notices", G_NOTICES)
	check(resultsOf(P, "General") == whole, "General, the page's name, finds all of it under the four headings it had, without its opening line" .. parts(resultsOf(P, "General"), whole))
	-- a switch in the results is the real thing
	k = find("hide the login message")
	tick(M, row(P, "check", "quiet"), true)
	check(n.db.quiet == true and P:Searching(), "ticked in the results, Hide the Login Message is on")
	n:Set("quiet", false); M.runTimers()
	-- where the bank can't be replaced, the text shows with its whole card only
	n.Bank.supported = false
	k = find("blizzard's interface")
	check(resultsOf(P, "General") == L("== Blizzard's Interface", "T: " .. NO_BANK_TEXT, G_BLIZZ[2], G_BLIZZ[3]), "where the bank can't be replaced: the card whole is its text and the bag bar's switch")   -- (by design since 2.6.1-beta1: and the Blizzard's Bags button's)
	k = find("replace the bank window")
	check(k.replaceBank == nil and resultsOf(P, "General") == "", "and its bank switch is not found, there being none")
	n.Bank.supported = true

	-- Keybindings: a key by its name; the callout as a heading with its text
	k = find("toggle travel mode")
	local b = shown(P, "bind")[1]
	check(#shown(P, "bind") == 1 and b.action == "BAGSMITH_TRAVEL" and under(P, b) == "Keybindings" and onPage(P, b) == "Keybindings" and titles(P):find("Keybindings", 1, true) ~= nil, "Keybindings: a key is found by its name, under Keybindings: " .. titles(P))
	k = find("confirm prompts")
	check(#shown(P, "bind") == 1 and shown(P, "bind")[1].action == "BAGSMITH_CONFIRMKEY" and under(P, shown(P, "bind")[1]) == "Keybindings", "another likewise")
	k = find("item menu")
	-- (by design since 2.5.0-beta4: Windows too, the Controller card's More Actions line: "Opens the item's menu")
	check(titles(P) == "Results:|Columns|Keybindings|Windows" and resultsOf(P, "Keybindings") == L("== Item Menu", "T: " .. MENU_TEXT) and #shown(P, "note") == 0 and #shown(P, "notebox") == 0,
		"Item Menu, the callout's title, finds it as a heading with its text, on a plain card: " .. titles(P))
	k = find("keybindings")
	local keysWhole = L("== Keybindings", "T: " .. KEYS_TEXT, KEY_ROWS, "== Item Menu", "T: " .. MENU_TEXT)
	check(resultsOf(P, "Keybindings") == keysWhole, "Keybindings, the page's name, finds all of it under the two headings it had, how to set a key as the first line of the first" .. parts(resultsOf(P, "Keybindings"), keysWhole))
	local how = shown(P, "text")[1]
	check(how.text.text == KEYS_TEXT and under(P, how) == "Keybindings" and onPage(P, how) == "Keybindings" and left(how) == 10 and top(how) < top(shown(P, "bind")[1]), "(that line is on the card there, above the first key)")
	k = find("keybind")
	check(resultsOf(P, "Keybindings") == keysWhole and titles(P):find("^Results:|Keybindings|") ~= nil, "a search for keybind, a part of the page's name, finds the same, how to set a key with it, and lists Keybindings first: " .. titles(P))
	_G.GetModifiedClick = function(a) if a == "SPLITSTACK" then return "ALT" end end
	k = find("item menu")
	check(resultsOf(P, "Keybindings") == L("== Item Menu", "T: " .. MENU_TEXT, "T: In your game, Alt+Left-click also splits the stack, so that click does that too."), "with Split Stack on Alt, the callout's second line comes with it")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 8 #2 and audit #18)
	_G.GetModifiedClick = nil

	-- Addon Sources, nothing installed: each card by its name, as a heading with its state
	local mr, mg, mb = n.Skins:Color("muted")
	local tr, tg, tb = n.Skins:Color("text")
	k = find("addon sources")
	local nothing = L("== Auction Prices :: No price addon installed", A_PRICES, "== Gear Upgrades :: No upgrade addon installed", A_PAWN, "== ItemTree :: Not installed", A_TREE)   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	check(resultsOf(P, "Addon Sources") == nothing and titles(P) == "Results:|Addon Sources", "Addon Sources, the page's name: its three cards as headings, each with its state at the right, and their sentences" .. parts(resultsOf(P, "Addon Sources"), nothing))
	local quiet, placed = true, true
	for _, h in ipairs(shown(P, "head")) do
		if not same(h.state.textColor, mr, mg, mb) then quiet = false end
		if not (h.state.points[1][1] == "BOTTOMRIGHT" and h.state.points[1][2] == -2 and not (h.info and h.info:IsShown())) then placed = false end
	end
	check(#shown(P, "head") == 3 and quiet and placed, "each state at the right end of its heading's line, quiet while the addon is not installed, and no (i) beside the name")
	k = find("gear upgrades")
	check(resultsOf(P, "Addon Sources") == L("== Gear Upgrades :: No upgrade addon installed", A_PAWN), "Gear Upgrades by its name: its card whole")   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	k = find("auction prices")
	check(resultsOf(P, "Addon Sources") == L("== Auction Prices :: No price addon installed", A_PRICES), "Auction Prices likewise")

	-- Profile: the Create Profile row, the list under All Profiles, the shares and the two buttons
	k = find("create profile")
	check(titles(P) == "Results:|Profile" and resultsOf(P, "Profile") == L("== Profile: Default", "[____] [Create Profile]"), "Profile: Create Profile is found by its name, under Profile: Default, the plain card's name: " .. resultsOf(P, "Profile"))
	k = find("delete")
	local l = shown(P, "profiles")[1]
	check(l and under(P, l) == "All Profiles" and onPage(P, l) == "Profile" and resultsOf(P, "Profile") == L("== All Profiles", "{Default  (this character) }"), "the list of profiles is found under All Profiles, the heading it had: " .. resultsOf(P, "Profile"))
	k = find("all profiles")
	check(resultsOf(P, "Profile") == L("== All Profiles", "T: " .. ASSIGN_TEXT, "{Default  (this character) }"), "All Profiles finds the list with the text about Assign, Copy and Delete")
	k = find("the items you've starred")
	check(k.shareFavorites == "check" and under(P, row(P, "check", "shareFavorites")) == "Shared Between Characters" and onPage(P, row(P, "check", "shareFavorites")) == "Profile" and keyList(P) == "shareFavorites", "a share is found by its help, under Shared Between Characters")
	k = find("section order and hidden sections")
	check(k.shareSectionOrder == "check" and under(P, row(P, "check", "shareSectionOrder")) == "Shared Between Characters", "and by its name")
	k = find("shared between characters")
	check(resultsOf(P, "Profile") == L("== Shared Between Characters", P_SHARED), "Shared Between Characters finds its card whole, its text and its seven switches")
	k = find("share this profile")
	check(btns(P) == "Share This Profile" and under(P, btn(P, "Share This Profile")) == "Profile Codes" and onPage(P, btn(P, "Share This Profile")) == "Profile", "Share This Profile is found by its name, under Profile Codes: " .. btns(P))
	k = find("import profile")
	check(btns(P) == "Import Profile" and under(P, btn(P, "Import Profile")) == "Profile Codes", "and Import Profile")
	k = find("profile codes")
	check(resultsOf(P, "Profile") == L("== Profile Codes", P_CODES), "Profile Codes finds its card whole")
	k = find("profile")
	local profileWhole = L("== Profile: Default", "T: This character uses: Default", "[____] [Create Profile]", "== All Profiles", "T: " .. ASSIGN_TEXT, "{Default  (this character) }", "== Shared Between Characters", P_SHARED, "== Profile Codes", P_CODES)
	check(resultsOf(P, "Profile") == profileWhole, "Profile, the page's name, finds all of it under the four headings it had" .. parts(resultsOf(P, "Profile"), profileWhole))

	-- Plugins: nothing installed
	-- (by design since 2.5.0-beta1, Shweep: "in beta 1 also remove info about gamepad plug within plugin area": no Featured plugins caption or card; the companion is retired)
	k = find("gamepad")
	check(#shown(P, "feat") == 0 and resultsOf(P, "Plugins") == "", "Plugins: nothing about the Gamepad companion to find")
	k = find("build a plugin")
	check(titles(P) == "Results:|Plugins" and resultsOf(P, "Plugins") == L("== Build a plugin", "T: " .. BUILD_TEXT) and #shown(P, "note") == 0, "Build a plugin, the callout's title, finds it as a heading with its text")
	-- (by design since 2.0.0-beta31: the new callout is found by its title too, whole)
	k = find("what plugins can do")
	check(titles(P) == "Results:|Plugins" and resultsOf(P, "Plugins") == L("== What plugins can do", WHAT_TEXTS) and #shown(P, "note") == 0, "What plugins can do, the callout's title, finds it as a heading with its four texts")
	k = find("installed plugins")
	check(resultsOf(P, "Plugins") == L("== Installed plugins", "T: " .. NO_PLUGINS_TEXT), "Installed plugins finds the first card, which says none is installed")
	k = find("plugins")
	-- (by design since 2.0.0-beta31: four headings, What plugins can do the third)
	local pluginsWhole = L("== Installed plugins", "T: " .. NO_PLUGINS_TEXT, "== What plugins can do", WHAT_TEXTS, "== Build a plugin", "T: " .. BUILD_TEXT)
	check(resultsOf(P, "Plugins") == pluginsWhole, "Plugins, the page's name, finds all of it under its four headings" .. parts(resultsOf(P, "Plugins"), pluginsWhole))

	-- Advanced: the switch, each command, the button
	k = find("debug messages in chat")
	check(k.debug == "check" and under(P, row(P, "check", "debug")) == "Advanced" and onPage(P, row(P, "check", "debug")) == "Advanced" and titles(P) == "Results:|Advanced" and resultsOf(P, "Advanced") == L("== Advanced", V_TOP[3]), "Advanced: Debug Messages in Chat is found by its name, under Advanced")
	k = find("/bs errors")
	local c = shown(P, "cmd")[1]
	check(#shown(P, "cmd") == 1 and c.cmd.text == "/bs errors" and under(P, c) == "Troubleshooting Commands" and onPage(P, c) == "Advanced", "a command is found by its name, under Troubleshooting Commands")
	k = find("every item with its category")
	check(#shown(P, "cmd") == 1 and shown(P, "cmd")[1].cmd.text == "/bs dump" and resultsOf(P, "Advanced") == L("== Troubleshooting Commands", V_CMDS[3]), "and by what it does")
	k = find("troubleshooting commands")
	check(resultsOf(P, "Advanced") == L("== Troubleshooting Commands", V_CMDS), "Troubleshooting Commands finds its three commands")
	k = find("reset to defaults")
	check(btns(P) == "Reset to Defaults" and under(P, btn(P, "Reset to Defaults")) == "Reset" and onPage(P, btn(P, "Reset to Defaults")) == "Advanced" and resultsOf(P, "Advanced") == L("== Reset", V_RESET[2]), "Reset to Defaults is found by its name, alone, under Reset")
	k = find("advanced")
	local advWhole = L("== Advanced", V_TOP[3], "== Troubleshooting Commands", V_CMDS, "== Reset", V_RESET)
	check(resultsOf(P, "Advanced") == advWhole, "Advanced, the page's name, finds all of it under the three headings it had" .. parts(resultsOf(P, "Advanced"), advWhole))
	-- the button in the results is the real thing
	k = find("reset to defaults")
	click(M, btn(P, "Reset to Defaults"))
	check(n.Popups.confirm:IsShown() and n.Popups.confirm.text.text:find("Reset the \"Default\" profile to defaults?", 1, true) ~= nil and P:Searching(), "pressed in the results, Reset to Defaults asks as it does on its page")
	click(M, n.Popups.confirm.no)

	-- the search over: the page it started from, and the six pages folded as before
	P:SetQuery(""); M.runTimers()
	check(not P:Searching() and P.page == "look" and #shown(P, "pagetitle") == 1 and #shown(P, "head") == 0, "clearing the box is back on the page it started from")
	local foldedStill = true
	for _, S in ipairs(SIX) do
		go(P, M, S.page)
		if not (openOnes(P) == "" and outline(P) == S.all) then foldedStill = false end
	end
	check(foldedStill, "searching opened nothing: each of the six pages is folded as before, word for word")
	-- a page left with a card open is as it was left
	go(P, M, "general")
	click(M, more(P, "Notices"))
	find("tooltips")
	check(#shown(P, "more") == 0 and P:Searching(), "(searched from General with Notices open)")
	P:SetQuery(""); M.runTimers()
	check(P.page == "general" and openOnes(P) == "Notices" and outline(P) == generalPage("Notices"), "the search over, General is as it was left: Notices open, the others folded")
	check((n.errors or 0) == 0, "no errors")
	tidy()
end
do
	-- Addon Sources with the addons installed, and a plugin installed
	local n, M, P = boot("classic", nil, { ah = true, it = true, pawn = "off", addons = { { name = "Third_Thing", title = "Third Thing", notes = "Does a third thing.", meta = { ["X-BagSmith-Plugin"] = "third-thing", ["X-BagSmith-API"] = "1", Version = "1.2.3", Author = "Someone" }, loaded = true, enabled = true, deps = { "BagSmith" } } } })
	go(P, M, "look")
	local mr, mg, mb = n.Skins:Color("muted")
	local tr, tg, tb = n.Skins:Color("text")
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	local k = find("auction price source")
	local dd = row(P, "dropdown", "priceSource")
	local h = headOver(P, dd)
	check(k.priceSource == "dropdown" and h.text.text == "Auction Prices" and onPage(P, dd) == "Addon Sources" and h.state:IsShown() and h.state.text == "Using Auctionator" and same(h.state.textColor, tr, tg, tb),
		"Auction Price Source is found by its name, under Auction Prices, whose heading says Using Auctionator in the text color")
	k = find("in the order listed")
	check(k.priceSource == "dropdown" and under(P, row(P, "dropdown", "priceSource")) == "Auction Prices", "and by its help")
	k = find("section and filter rules")
	h = headOver(P, row(P, "check", "useItemTree"))
	check(k.useItemTree == "check" and h.text.text == "ItemTree" and h.state.text == "Installed" and same(h.state.textColor, tr, tg, tb) and keyList(P) == "useItemTree", "Section and Filter Rules is found under ItemTree, whose heading says Installed")
	k = find("used by my professions")
	check(k.useItemTree == "check" and under(P, row(P, "check", "useItemTree")) == "ItemTree", "and by its help")
	k = find("hold back in the loot helper")
	check(keyList(P) == "makeRoomHoldItemTree,makeRoomHoldPawn" and under(P, row(P, "check", "makeRoomHoldItemTree")) == "ItemTree" and under(P, row(P, "check", "makeRoomHoldPawn")) == "Gear Upgrades" and heads(P) == "Gear Upgrades|ItemTree",
		"Hold Back in the Loot Helper finds both rows of that name, ItemTree's under ItemTree and Pawn's under Gear Upgrades: " .. heads(P))   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	k = find("hold back in the disenchant helper")
	check(keyList(P) == "deHoldItemTree,deHoldPawn" and under(P, row(P, "check", "deHoldItemTree")) == "ItemTree" and under(P, row(P, "check", "deHoldPawn")) == "Gear Upgrades", "Hold Back in the Disenchant Helper likewise")   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	k = find("gear it keeps for its dust")
	check(keyList(P) == "deHoldItemTree", "a Hold Back row is found by its help")
	k = find("upgrade addons says is an upgrade")
	h = headOver(P, row(P, "check", "deHoldPawn"))
	check(keyList(P) == "deHoldPawn,makeRoomHoldPawn" and h.text.text == "Gear Upgrades" and h.state.text == "Using Pawn, arrows off" and same(h.state.textColor, mr, mg, mb), "the two Hold Back rows by their help, under Gear Upgrades, whose heading says Pawn's arrows are off, quietly")   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	k = find("addon sources")
	-- (by design since 2.0.0-beta31: the Works with line names TradeSkillMaster too)
	local whole = L("== Auction Prices :: Using Auctionator", "T: " .. PRICES_TEXT, "[v] priceSource: Auction Price Source = Automatic // " .. SOURCE_HELP, "T: Works with: Auctionator (installed), Blackthornes Tradeskills (not installed), TradeSkillMaster (not installed)",
		"== Gear Upgrades :: Using Pawn, arrows off", "T: " .. PAWN_TEXT, "[v] upgradeSource: Upgrade Source = Automatic // " .. UPG_SOURCE_HELP, "T: " .. PAWN_OFF_TEXT, "[x] makeRoomHoldPawn: Hold Back in the Loot Helper // " .. PAWN_HELP, "[ ] deHoldPawn: Hold Back in the Disenchant Helper // " .. PAWN_DE_HELP, "T: " .. UPG_WORKS_PAWN,   -- (by design since 2.3.0-beta1: the plain-words pass, audit #20)
		"== ItemTree :: Installed", "T: " .. TREE_TEXT, "[x] useItemTree: Section and Filter Rules // " .. RULES_HELP, "[x] makeRoomHoldItemTree: Hold Back in the Loot Helper // " .. TREE_LOOT_HELP, "[x] deHoldItemTree: Hold Back in the Disenchant Helper // " .. TREE_DE_HELP)   -- (by design since 2.2.0-beta1: Pawn's card became Gear Upgrades, a job card like Auction Prices, between it and ItemTree)
	check(resultsOf(P, "Addon Sources") == whole, "Addon Sources, the page's name, finds all of it: three headings with their states, every text and row" .. parts(resultsOf(P, "Addon Sources"), whole))
	-- a row in the results is the real thing
	k = find("section and filter rules")
	tick(M, row(P, "check", "useItemTree"), false)
	check(n.db.useItemTree == false and P:Searching(), "unticked in the results, Section and Filter Rules is off")
	n:Set("useItemTree", true); M.runTimers()
	-- an installed plugin
	k = find("someone")
	local plug = shown(P, "plug")[1]
	check(#shown(P, "plug") == 1 and under(P, plug) == "Installed plugins" and onPage(P, plug) == "Plugins" and resultsOf(P, "Plugins") == L("== Installed plugins", THIRD_ROW), "Plugins: an installed plugin is found by its author, under Installed plugins")
	k = find("featured plugins")
	check(resultsOf(P, "Plugins") == "", "Featured plugins finds nothing on Plugins: there is no featured card")   -- (by design since 2.5.0-beta1, Shweep: "in beta 1 also remove info about gamepad plug within plugin area": no Featured plugins caption or card; the companion is retired)
	P:SetQuery(""); M.runTimers()
	go(P, M, "addons")
	check(openOnes(P) == "" and keyList(P) == "" and mores(P) == "Auction Prices = Using Auctionator | Gear Upgrades = Using Pawn, arrows off | ItemTree = Installed", "the search over, Addon Sources is folded as before: " .. mores(P))
	check((n.errors or 0) == 0, "no errors")
	_G.C_AddOns = nil
	tidy()
end

------------------------------------------------------------------------
-- 10. Links to the headings these pages had still land
------------------------------------------------------------------------
do
	local n, M, P = boot("classic")
	-- a heading that is now a plain card's name: the link lands on the card and opens nothing
	local PLAIN = { { "general", "Opening BagSmith", 1 }, { "general", "opening bagsmith", 1 }, { "keys", "Keybindings", 1 }, { "profile", "Profile: Default", 1 }, { "profile", "Profile", 1 }, { "profile", "All Profiles", 1 },
		{ "profile", "all profiles", 1 }, { "plugins", "Installed plugins", 1 }, { "advanced", "Advanced", 1 } }   -- (by design since 2.5.0-beta1: no Featured plugins card to land on)
	for _, link in ipairs(PLAIN) do
		go(P, M, "look")
		local ok, y = P:Open(link[1], link[2])
		M.runTimers()
		local c = shown(P, "card")[link[3]]
		check(ok == true and y ~= nil and P.page == link[1] and c and y == top(c) and openOnes(P) == "" and #shown(P, "head") == 0 and (link[3] == 2 or y == bottom(shown(P, "text")[1])),
			"a link to " .. link[1] .. " > " .. link[2] .. " lands on the plain card, and opens nothing (" .. tostring(y) .. ")")
	end
	-- a heading that is now a folded card: the link opens it, and only it
	local FOLDED = { { "general", "Tooltips" }, { "general", "Blizzard's Interface" }, { "general", "Notices" }, { "general", "notices" }, { "addons", "Auction Prices" }, { "addons", "ItemTree" }, { "addons", "Gear Upgrades" },
		{ "addons", "itemtree" }, { "profile", "Shared Between Characters" }, { "profile", "Profile Codes" }, { "advanced", "Troubleshooting Commands" }, { "advanced", "Reset" }, { "advanced", "reset" } }
	for _, link in ipairs(FOLDED) do
		go(P, M, "look")
		local ok, y = P:Open(link[1], link[2])
		M.runTimers()
		local want
		for _, m in ipairs(shown(P, "more")) do if m.title:lower() == link[2]:lower() then want = m end end
		check(ok == true and y ~= nil and P.page == link[1] and want and openOnes(P) == want.title and y == top(want), "a link to " .. link[1] .. " > " .. link[2] .. " opens that card, only that, and lands on it (" .. tostring(y) .. ")")
	end
	-- as the page stands once the card a link opened before has folded
	local ok, y = P:Open("general", "Tooltips")
	local yTips = y
	ok, y = P:Open("general", "Notices")
	check(ok and openOnes(P) == "Notices" and y == top(more(P, "Notices")) and y == yTips + 72 and outline(P) == generalPage("Notices"), "General: a link to Notices folds the card a link opened before, and lands where Notices stands with the others folded")
	ok, y = P:Open("general", "Tooltips")
	check(ok and openOnes(P) == "Tooltips" and y == yTips and outline(P) == generalPage("Tooltips"), "and a link back to Tooltips")
	-- a callout: the link lands on it
	for _, link in ipairs({ { "keys", "Item Menu" }, { "keys", "item menu" }, { "plugins", "Build a plugin" } }) do
		go(P, M, "look")
		ok, y = P:Open(link[1], link[2])
		M.runTimers()
		-- (by design since 2.0.0-beta31: Plugins has two callouts; the link lands on the one it names, and its box)
		local nt, box
		for _, w in ipairs(shown(P, "note")) do if w.title:lower() == link[2]:lower() then nt = w end end
		for _, b in ipairs(shown(P, "notebox")) do if nt and top(b) == top(nt) then box = b end end
		check(ok == true and y ~= nil and P.page == link[1] and nt and y == top(nt) and box ~= nil and #shown(P, "head") == 0, "a link to " .. link[1] .. " > " .. link[2] .. " lands on the callout (" .. tostring(y) .. ")")
	end
	-- the scroll goes there
	P.scroll.h = 300
	ok, y = P:Open("keys", "Item Menu")
	local room = math.max(0, P.frame.child:GetHeight() - P.scroll:GetHeight())
	check(ok and room > 0 and y - 4 > 0 and P.scroll:GetVerticalScroll() == math.min(room, y - 4), "the page is scrolled to the callout a link names")
	ok, y = P:Open("profile", "Profile Codes")
	room = math.max(0, P.frame.child:GetHeight() - P.scroll:GetHeight())
	check(ok and room > 0 and P.scroll:GetVerticalScroll() == math.min(room, y - 4) and P.scroll:GetVerticalScroll() > 0, "and to a folded card a link opens")
	P.scroll.h = nil
	-- a heading of another page, or none
	ok, y = P:Open("general", "Reset")
	check(ok == true and y == nil and P.page == "general" and openOnes(P) == "Tooltips", "(a heading the page does not have leaves it at the top, as it was)")
	ok, y = P:Open("advanced")
	check(ok == true and y == nil and P.page == "advanced" and row(P, "check", "debug") ~= nil, "(and a link to the page alone opens it)")
	check(P:Open("nosuchpage", "Reset") == false, "(a page Settings does not have opens nothing)")
	check((n.errors or 0) == 0, "no errors")
	-- with a profile of another name, and with the Gamepad plugin installed
	n, M, P = boot("modern", nil, { profiles = { Alts = {} }, addons = { gamepad() } })
	n.Profiles:Use("Alts"); M.runTimers()
	go(P, M, "look")
	ok, y = P:Open("profile", "Profile: Alts")
	check(ok and y == top(shown(P, "card")[1]) and P.page == "profile", "the plain card answers to the name of the profile in use")
	ok, y = P:Open("profile", "Profile: Default")
	check(ok and y == nil, "(and not to another profile's)")
	ok, y = P:Open("plugins", "Featured plugins")
	check(ok and y == nil and P.page == "plugins" and #shown(P, "card") == 1, "there is no Featured card for a link to land on: the top of the page (by design since 2.5.0-beta1, the companion retired)")
	ok, y = P:Open("plugins", "Build a plugin")
	-- (by design since 2.0.0-beta31: What plugins can do stands between the card and Build a plugin)
	check(ok and y == top(note(P, "Build a plugin")) and top(note(P, "What plugins can do")) == bottom(shown(P, "card")[1]) + 8 and y == bottom(shown(P, "notebox")[1]) + 8, "the callout is still there, under What plugins can do, under the one card")
	check((n.errors or 0) == 0, "no errors")
	_G.C_AddOns = nil
	tidy()
end
do
	-- as What's New's notes link to them
	local n, M, P = boot("modern")
	local WN = n.WhatsNew
	local MINE = { general = true, keys = true, addons = true, profile = true, plugins = true, advanced = true }
	local t = WN.Linkify("Turn it off in Settings > General > Tooltips.")
	check(t == "Turn it off in " .. WN.LINK_COLOR .. "|Hbagsmith:settings:general:Tooltips|hSettings > General > Tooltips|h|r.", "a note's Settings > General > Tooltips is a link: " .. t)
	go(P, M, "look")
	check(WN.OnLink("bagsmith:settings:general:Tooltips") == true and P.page == "general" and openOnes(P) == "Tooltips" and row(P, "check", "helpTips") ~= nil, "and it opens General with Tooltips open")
	t = WN.Linkify("pick one in Settings > Addon Sources > Auction Prices.")
	check(t:find("|Hbagsmith:settings:addons:Auction Prices|hSettings > Addon Sources > Auction Prices|h|r.", 1, true) ~= nil and WN.OnLink("bagsmith:settings:addons:Auction Prices") == true and P.page == "addons" and openOnes(P) == "Auction Prices",
		"Settings > Addon Sources > Auction Prices opens that card")
	t = WN.Linkify("Just uncheck them in Settings > Profile > Shared Between Characters.")
	check(t:find("|Hbagsmith:settings:profile:Shared Between Characters|h", 1, true) ~= nil and WN.OnLink("bagsmith:settings:profile:Shared Between Characters") == true and openOnes(P) == "Shared Between Characters" and row(P, "check", "shareFavorites") ~= nil,
		"Settings > Profile > Shared Between Characters opens that card, with its switches")
	check(WN.OnLink("bagsmith:settings:keys:") == true and P.page == "keys" and WN.OnLink("bagsmith:settings:plugins:") == true and P.page == "plugins" and #shown(P, "pagetitle") == 1, "Settings > Keybindings and Settings > Plugins open their pages")
	-- every direction in What's New that names one of these pages opens it
	local count, failed = {}, {}
	for _, e in ipairs(WN.ENTRIES) do
		for _, it in ipairs(e.items) do
			for key, heading in WN.Linkify(it):gmatch("|Hbagsmith:settings:([%w]+):([^|]*)|h") do
				if MINE[key] then
					count[key] = (count[key] or 0) + 1
					P.moreOpen = {}
					go(P, M, "look")
					local ok = WN.OnLink("bagsmith:settings:" .. key .. ":" .. heading)
					local title = shown(P, "pagetitle")[1]
					local lands = heading == "" or openOnes(P):lower() == heading:lower()
					if not (ok == true and P.page == key and title and title.page == key and #shown(P, "head") == 0 and lands) then failed[#failed + 1] = key .. ":" .. heading end
				end
			end
		end
	end
	check((count.general or 0) >= 4 and (count.addons or 0) >= 1 and (count.profile or 0) >= 2 and (count.plugins or 0) >= 1 and (count.keys or 0) >= 1 and #failed == 0,
		"every note in What's New that says Settings > General, Addon Sources, Profile, Plugins or Keybindings still opens that page, and the folded card it names (" .. table.concat(failed, ", ") .. ")")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 11. The list of pages, and nothing here has a long dash
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local names = {}
	for _, b in ipairs(P.navRows) do if b:IsShown() then names[#names + 1] = b.group and ("[" .. b.group .. "]") or b.text.text end end
	local list = table.concat(names, "|")
	check(list:find("^General|%[Look%]|") ~= nil and list:find("|[System]|Keybindings|Addon Sources|Profile|Plugins|Advanced", 1, true) ~= nil and list:sub(-9) == "|Advanced", "General leads the list, and System's five pages end it, as before: " .. list)
	check(P.page == "general" and outline(P) == generalPage(), "Settings opens on General, folded")
	local f = assert(io.open("tests/releases/2.0/core_2_0_0_beta8_system_tests.lua", "r"))
	local src = f:read("*a"); f:close()
	check(not src:find("\226\128\148", 1, true) and not src:find("\226\128\147", 1, true), "no em dash or en dash in this set")
	check((n.errors or 0) == 0, "no errors")
	tidy()
end
