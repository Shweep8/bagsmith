-- ======== 2.0.0-beta35 (Shweep, 3 Dec: "All above sounds good including your optional suggestions, build") ========
-- His question: "If you are a new player and have enchanting does Quick Setup and the Enchanter prompt compete with each
-- other? Should we add DE Helper and Loot Helper to Setup (Skip DE Helper in quick setup if you don't have enchanting)".
-- They did: Quick Setup opens the bags, and the bags opening set the enchanter offer off, over it. The plan he took
-- ("Your picks are fine"), and the follow-up ("anything else like this worth considering for quick setup?"):
--   1. A Helpers step in Quick Setup, before A Few More: Settings' own switches for the Loot Helper and, only for a
--      character with Enchanting, the Disenchant Helper; Soul Shards to Keep only for a warlock. Plain switches.
--   2. Next there with the Disenchant Helper off answers its offer on this character (Settings' Helper Opt-In says so,
--      with Ask Again); Skip Step, Import or closing first leave the offer for the next time the bags open.
--   3. One window at a time, Quick Setup, then What's New, then the enchanter offer: each waits while one before it is
--      open, and comes the next time the bags open.
--   4. The last page names the addons BagSmith is working with.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
-- o: new (a first install), enchanter, warlock, ah (Auctionator), it (ItemTree), pawn, version (as the running
-- version), seen (What's New seen), cdb (this character's saved data), profile
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = o.new and true or nil
	_G.Auctionator = o.ah and { API = { v1 = { GetAuctionPriceByItemLink = function() return 40 end, GetAuctionPriceByItemID = function() return 40 end,
		GetAuctionAgeByItemLink = function() return 1 end, GetAuctionAgeByItemID = function() return 1 end } } } or nil
	_G.BlackthornesTS_API, _G.TSM_API = nil, nil
	_G.ItemTreeAPI = o.it and { version = 1, IsReady = function() return true end, RequestData = function() end, RegisterReadyCallback = function() end,
		RegisterChangeCallback = function() end, GetItemFacts = function(id) return { itemId = id, known = false } end } or nil
	_G.PawnShouldItemLinkHaveUpgradeArrow = o.pawn and function() return false end or nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice, _G.BagSmithDisenchantOffer = nil, nil, nil
	if o.new then _G.BagSmithDB = nil
	else _G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = o.profile or { skin = "modern" } }, whatsNewSeen = o.seen or "2.0.0" } end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	if o.warlock then _G.UnitClass = function() return "Warlock", "WARLOCK" end end
	local n = M.loadAddon("BagSmith")
	_G.IsSpellKnown = o.enchanter and function(id) return id == n.Disenchant.SPELL_ID end or nil
	if o.version then n.version = o.version end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 4 do M.runTimers() end
	return n, M, n.SettingsPanel, n.QuickSetup
end
local function tick(M) for _ = 1, 4 do M.runTimers() end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function top(w) return -(w.points[1][5]) end
-- the step's rows, top to bottom: "key=label" ("|" then its help when asked)
local function rows(P, withHelp)
	local t = {}
	for _, pool in ipairs({ "check", "step", "pick", "seg", "toggles" }) do for _, w in ipairs(shown(P, pool)) do t[#t + 1] = w end end
	table.sort(t, function(a, b) return top(a) < top(b) end)
	local out = {}
	for i, w in ipairs(t) do out[i] = tostring(w.key) .. "=" .. tostring(w.text and w.text.text) .. (withHelp and ("|" .. tostring(w.help and w.help:IsShown() and w.help.text or "")) or "") end
	return table.concat(out, "; ")
end
local function row(P, pool, key) for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function column(QS) local t = {}; for _, b in ipairs(QS.col.rows) do t[#t + 1] = b.name.text .. "=" .. tostring(b.value.text) end; return table.concat(t, "; ") end
local function value(QS, name) for _, b in ipairs(QS.col.rows) do if b.name.text == name then return b.value.text end end end
local function lines(QS) local t = {}; for _, l in ipairs(QS.center.lines) do if l:IsShown() then t[#t + 1] = l.text end end; return table.concat(t, " / ") end
local function more(P, title) for _, w in ipairs(shown(P, "more")) do if w.title == title then return w end end end
local function button(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
local function offerShown() local f = _G.BagSmithDisenchantOffer; return f ~= nil and f:IsShown() and true or false end
local function wnShown() local f = _G.BagSmithWhatsNew; return f ~= nil and f:IsShown() and true or false end
local function reopen(n, M) n.Window:Hide(); M.runTimers(); n.Window:Show(); tick(M) end
local HELPERS = 14   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth, Helpers the eleventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Helpers the twelfth, after Auto Size)   -- (by design since 2.3.0-beta5: Helpers the fourteenth, with Pinned Sections, Frame Weight and Junk & Unusable in, Finishing Touches out)
-- what each helper does: the step's line, a sentence each
local LOOT_LINE = "When your bags are too full for your loot, the Loot Helper shows ways to make room, then picks up the rest."
local SHARD_LINE = "It can clear Soul Shards too, and always leaves you the number you keep."
local DE_LINE = "The Disenchant Helper lists the gear in your bags you could disenchant and takes you through it one click at a time."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 6 #3)
-- the rows' own help, as Settings has it
local DE_HELP = "Adds the Disenchant Helper button by the Gear Sets shield. /bs de and its keybinding open it too."
local SHARD_HELP = "|cff8788eeWarlocks|r only."

------------------------------------------------------------------------
-- 1. The Helpers step: what it is, and who sees which row
------------------------------------------------------------------------
do
	local n, M, P, QS = boot()
	local names = {}
	for i, s in ipairs(QS.STEPS) do names[i] = s.name end
	check(#QS.STEPS == 15 and table.concat(names, ", ") == "Skin, View, Windows, Auto Size, Sections, Pinned Sections, Item Icons, Frame Colors, Junk & Unusable, Tabs, Position, Collapsible, Combat, Helpers, A Few More",   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth, Helpers the eleventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: thirteen steps, Auto Size the fourth)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
		"eleven steps, Helpers before A Few More: " .. table.concat(names, ", "))
	local s = QS.STEPS[HELPERS]
	check(s.ask == "Want a helping hand?" and not s.sub and s.line == nil and type(s.lineFor) == "function" and table.concat(s.rows, ",") == "makeRoom,shardKeep,deEnabled"
		and s.only.deEnabled == "enchanter" and s.only.shardKeep == "warlock" and s.only.makeRoom == nil and s.offer == true, "its question, its line, its three rows (the shards under the Loot Helper, which clears them), two of them only for some")
	for _, id in ipairs(s.rows) do check(P.ROWS[id] ~= nil and P.RowPage(id) ~= nil, id .. ": a row of Settings' own, on a page") end
	check(P.ROWS.makeRoom.kind == "Check" and P.ROWS.makeRoom.label == "Show Loot Helper When Loot Won't Fit" and P.ROWS.makeRoom.help == nil
		and P.ROWS.deEnabled.kind == "Check" and P.ROWS.deEnabled.label == "Disenchant Helper"
		and P.ROWS.deEnabled.help == DE_HELP
		and P.ROWS.shardKeep.kind == "Step" and P.ROWS.shardKeep.label == "Soul Shards to Keep" and P.ROWS.shardKeep.step == 1 and P.ROWS.shardKeep.fmt == "%d"
		and P.ROWS.shardKeep.help == SHARD_HELP and P.ROWS.shardKeep.info.lines[1]:find("you always keep this many", 1, true) ~= nil,
		"the rows keep the names and help Settings gave them")
	for _, id in ipairs(s.rows) do check(P.ROWS[id].setupHelp == nil, id .. ": no words of Quick Setup's own: a row reads the same in both") end
	check(QS.Says(s) == "Loot", "a character with neither: Your Setup says Loot")
	check((n.errors or 0) == 0, "no errors")
end
for _, skin in ipairs({ "modern", "classic" }) do
	for _, who in ipairs({ { tag = "neither" }, { tag = "an enchanter", enchanter = true }, { tag = "a warlock", warlock = true }, { tag = "an enchanting warlock", enchanter = true, warlock = true } }) do
		local tag = skin .. ", " .. who.tag
		local n, M, P, QS = boot({ enchanter = who.enchanter, warlock = who.warlock, profile = { skin = skin } })
		P:QuickSetup(); M.runTimers()
		QS:Go(HELPERS); M.runTimers()
		local want, line = { "makeRoom=Show Loot Helper When Loot Won't Fit|" }, { LOOT_LINE }
		if who.warlock then want[#want + 1] = "shardKeep=Soul Shards to Keep|" .. SHARD_HELP; line[#line + 1] = SHARD_LINE end
		-- (by design since 2.0.0-beta36, the beta35 audit's BS35-01 and Shweep's words: with the switch, what leaving it off means)
		if who.enchanter then want[#want + 1] = "deEnabled=Disenchant Helper|" .. DE_HELP; line[#line + 1] = DE_LINE; line[#line + 1] = "If you leave it off, BagSmith won't ask again on this character, but you can turn it on in Settings anytime." end
		local got = rows(P, true):gsub("\n", " ")
		check(got == table.concat(want, "; "), tag .. ": the rows it shows, Settings' own: " .. got)
		local said = {}
		for _, t in ipairs(texts(P)) do said[#said + 1] = (t:gsub("\n", " ")) end
		check(has(said, table.concat(line, " ")), tag .. ": the line says what each helper shown does: " .. table.concat(said, " / "))
		check(not table.concat(line, " "):lower():find("step", 1, true) and not table.concat(line, " "):find("%d"), tag .. ": and no count of steps (beta10's rule)")
		check(QS.count.text == "Step 14 of 15", tag .. ": " .. tostring(QS.count.text))   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth, Helpers the eleventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the twelfth of thirteen)   -- (by design since 2.3.0-beta5: fifteen steps; Pinned Sections, Frame Weight and Junk & Unusable came in, Finishing Touches went: steps renumbered)
		-- it fits the room a step has (beta10's measure), with all three rows and the line at its longest
		local room = 520 - (skin == "classic" and 66 or 50) - 46
		local h = P.frame.child:GetHeight()
		check(h <= room, tag .. ": the step (" .. h .. ") fits the room it has, " .. room)
		local pages = { "Loot Helper" }
		if who.warlock then pages[#pages + 1] = "Automations" end
		if who.enchanter then pages[#pages + 1] = "Disenchant Helper" end
		local where = #pages == 1 and "Find this later in Settings > Loot Helper."
			or ("Find these later in Settings > " .. (#pages == 2 and (pages[1] .. " and " .. pages[2]) or (pages[1] .. ", " .. pages[2] .. " and " .. pages[3])) .. ".")
		check(has(texts(P), where), tag .. ": where they are in Settings: " .. where)
		local pt = shown(P, "ptitle")
		check(#pt == 1 and pt[1].text.text == "Want a helping hand?", tag .. ": its question")
		-- the switches work as Settings' do
		local lh = row(P, "check", "makeRoom")
		lh.box:SetChecked(false); lh.box:GetScript("OnClick")(lh.box); M.runTimers()
		check(n.db.makeRoom == false and value(QS, "Helpers") == "Off", tag .. ": the Loot Helper off: Your Setup says Off")
		lh = row(P, "check", "makeRoom")
		lh.box:SetChecked(true); lh.box:GetScript("OnClick")(lh.box); M.runTimers()
		check(n.db.makeRoom == true and value(QS, "Helpers") == "Loot", tag .. ": on again: Loot")
		if who.enchanter then
			local de = row(P, "check", "deEnabled")
			de.box:SetChecked(true); de.box:GetScript("OnClick")(de.box); M.runTimers()
			check(n.db.deEnabled == true and value(QS, "Helpers") == "Loot, Disenchant", tag .. ": the Disenchant Helper on: " .. tostring(value(QS, "Helpers")))
			n:Set("makeRoom", false); M.runTimers()
			check(value(QS, "Helpers") == "Disenchant", tag .. ": the Disenchant Helper alone")
		else
			n:Set("deEnabled", true); M.runTimers()
			check(value(QS, "Helpers") == "Loot", tag .. ": a Disenchant Helper on (the profile's) but not shown here is not said")
		end
		if who.warlock then
			local st = row(P, "step", "shardKeep")
			check(st and st.info and st.info:IsShown() and st.info.title == "Soul Shards to Keep" and st.info.lines[1]:find("you always keep this many", 1, true) ~= nil,
				tag .. ": Soul Shards to Keep keeps its (i), with what it means, as in Settings")
			st.plus:GetScript("OnClick")(st.plus); M.runTimers()
			st = row(P, "step", "shardKeep")
			st.plus:GetScript("OnClick")(st.plus); M.runTimers()
			check(n.db.shardKeep == 2, tag .. ": Soul Shards to Keep goes up by one a click: " .. tostring(n.db.shardKeep))
		end
		check((n.errors or 0) == 0, tag .. ": no errors")
	end
end
do
	-- Settings draws the same rows, in its own words (no Quick Setup help there)
	local n, M, P = boot({ enchanter = true, warlock = true })
	P:Show(); M.runTimers()
	P:ShowPage("loothelper"); M.runTimers()
	local w = row(P, "check", "makeRoom")
	check(w and w.text.text == "Show Loot Helper When Loot Won't Fit" and not (w.help:IsShown() and w.help.text ~= ""), "Settings > Loot Helper: the switch as before, no help line")
	check(has(texts(P), LOOT_LINE), "and the page still opens with the line the step's first sentence is")
	P:ShowPage("dehelper"); M.runTimers()
	w = row(P, "check", "deEnabled")
	check(w and w.text.text == "Disenchant Helper" and w.help.text:gsub("\n", " ") == "Adds the Disenchant Helper button by the Gear Sets shield. /bs de and its keybinding open it too.", "Settings > Disenchant Helper: the switch and its help as before")
	P:ShowPage("automation"); M.runTimers()
	w = row(P, "step", "shardKeep")
	check(w and w.text.text == "Soul Shards to Keep" and w.help.text:find("Warlocks", 1, true) ~= nil, "Settings > Automations: Soul Shards to Keep, for warlocks only, as before")
	check(w and w.info and w.info:IsShown() and w.info.title == "Soul Shards to Keep" and w.info.lines[1] == "Soul Shards are only cleared when you click Clear Shards (on their section in your bags) or use the Loot Helper, and you always keep this many. Shards in your soul bag count toward it and are never cleared.",
		"and its (i), word for word")
	P:SetQuery("soul shards"); M.runTimers()
	check(row(P, "step", "shardKeep") ~= nil, "search finds Soul Shards to Keep")
	P:SetQuery("loot won't fit"); M.runTimers()
	check(row(P, "check", "makeRoom") ~= nil, "and the Loot Helper's switch")
	P:SetQuery("disenchant helper"); M.runTimers()
	check(row(P, "check", "deEnabled") ~= nil, "and the Disenchant Helper's")
	P:SetQuery(""); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. The enchanter offer and Quick Setup
------------------------------------------------------------------------
do
	-- someone new with Enchanting: Quick Setup opens by itself, and the offer does not open over it
	local n, M, P, QS = boot({ new = true, enchanter = true })
	check(QS:IsOpen() and QS.opened == "auto" and n.Window.main.frame:IsShown(), "(setup) a first install: Quick Setup open, the bags beside it")
	check(not offerShown() and n.Disenchant.offeredThisSession == nil, "the enchanter offer waits (it opened over Quick Setup until now)")
	-- the bags opened again while Quick Setup is open: still waiting
	reopen(n, M)
	check(QS:IsOpen() and not offerShown(), "the bags opened again while Quick Setup is open: still waiting")
	-- Next on the Helpers step with it off: answered on this character
	QS:Go(HELPERS); M.runTimers()
	QS:Next(); M.runTimers()
	check(QS.step == HELPERS + 1 and n.cdb.deOfferSetup == true and not n.cdb.deOfferDeclined and n.db.deEnabled == false, "Next with the helper off answers the offer here")
	QS:Exit(); M.runTimers()
	reopen(n, M)
	check(not QS:IsOpen() and not offerShown(), "Quick Setup closed, the bags opened: no offer")
	-- Settings' Helper Opt-In says so, with Ask Again
	P:Show(); M.runTimers(); P:ShowPage("dehelper"); M.runTimers()
	local m = more(P, "Helper Opt-In")
	check(m ~= nil and m.summary == "Left off in Quick Setup", "Helper Opt-In: " .. tostring(m and m.summary))
	P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers()
	check(has(texts(P), "This character left the helper off in Quick Setup, so BagSmith doesn't offer it. Ask Again brings the offer back the next time you open your bags, or turn it on above."), "its words")
	local again = button(P, "Ask Again")
	check(again ~= nil, "Ask Again is there")
	again:GetScript("OnClick")(again); M.runTimers()
	check(n.cdb.deOfferSetup == nil and n.cdb.deOfferDeclined == nil and more(P, "Helper Opt-In").summary == "Offered when you open your bags", "Ask Again: the answer is gone")
	P:Hide(); M.runTimers()
	reopen(n, M)
	check(offerShown(), "and the offer comes the next time the bags open")
	-- it persists for the character
	check((n.errors or 0) == 0, "no errors")
end
do
	-- Next with it on: as Add Now; a Don't Ask Again already given stays
	local n, M, P, QS = boot({ enchanter = true })
	P:QuickSetup(); M.runTimers()
	QS:Go(HELPERS); M.runTimers()
	n:Set("deEnabled", true); M.runTimers()
	QS:Next(); M.runTimers()
	check(n.db.deEnabled == true and n.cdb.deOfferSetup == false and not n.cdb.deOfferDeclined, "Next with it on: on, nothing to answer")
	local n2, M2, P2, QS2 = boot({ enchanter = true, cdb = { version = 1, firstSeen = {}, deOfferDeclined = true } })
	P2:QuickSetup(); M2.runTimers()
	QS2:Go(HELPERS); M2.runTimers()
	QS2:Next(); M2.runTimers()
	check(n2.cdb.deOfferDeclined == true and n2.cdb.deOfferSetup == false, "Don't Ask Again given before: kept as it is")
	-- no Enchanting: Next answers nothing
	local n3, M3, P3, QS3 = boot()
	P3:QuickSetup(); M3.runTimers()
	QS3:Go(HELPERS); M3.runTimers()
	QS3:Next(); M3.runTimers()
	check(n3.cdb.deOfferSetup == false, "no Enchanting: the step answers nothing")
	-- Skip Step: not answered; the offer comes after Quick Setup has closed
	local n4, M4, P4, QS4 = boot({ enchanter = true })
	P4:QuickSetup(); M4.runTimers()
	QS4:Go(HELPERS); M4.runTimers()
	QS4:Skip(); M4.runTimers()
	check(n4.cdb.deOfferSetup == false and not QS4.picked[HELPERS], "Skip Step: not answered")
	reopen(n4, M4)
	check(not offerShown(), "still waiting while Quick Setup is open")
	QS4:Exit(); M4.runTimers()
	check(not offerShown(), "not at Done itself")
	reopen(n4, M4)
	check(offerShown(), "the next time the bags open, it comes")
	-- closed before the step (the X)
	local n5, M5, P5, QS5 = boot({ enchanter = true })
	P5:QuickSetup(); M5.runTimers()
	QS5:Go(3); M5.runTimers()
	P5:Hide(); M5.runTimers()
	reopen(n5, M5)
	check(not QS5:IsOpen() and offerShown() and n5.cdb.deOfferSetup == false, "closed before the step: the offer the next time the bags open")
	-- Quick Setup opened while the offer is showing: put away unanswered, back after
	local n6, M6, P6, QS6 = boot({ enchanter = true })
	n6.Window:Show(); tick(M6)
	check(offerShown() and n6.Disenchant.offeredThisSession == true, "(setup) the offer is showing")
	P6:QuickSetup(); M6.runTimers()
	check(QS6:IsOpen() and not offerShown() and n6.Disenchant.offeredThisSession == nil and n6.Disenchant.lastOfferAnswer == nil, "Quick Setup opened: the offer steps aside, unanswered")
	P6:Hide(); M6.runTimers()
	reopen(n6, M6)
	check(offerShown(), "and comes back the next time the bags open")
	-- Settings (not Quick Setup) open: the offer as before
	local n7, M7, P7 = boot({ enchanter = true })
	P7:Show(); M7.runTimers()
	n7.Window:Show(); tick(M7)
	check(offerShown(), "Settings open, not Quick Setup: the offer as before")
	for _, x in ipairs({ n, n2, n3, n4, n5, n6, n7 }) do check((x.errors or 0) == 0, "no errors") end
end
do
	-- the answer is kept for the character across a login; anything but true is false
	local cdb = { version = 1, firstSeen = {}, deOfferSetup = true }
	local n, M = boot({ enchanter = true, cdb = cdb })
	check(n.cdb.deOfferSetup == true and n.Disenchant:OfferDue() == false, "kept across a login: the offer is not due")
	local n2 = boot({ enchanter = true, cdb = { version = 1, firstSeen = {}, deOfferSetup = "yes" } })
	check(n2.cdb.deOfferSetup == false, "a value that isn't true loads as false")
	local n3 = boot({ enchanter = true })
	check(n3.cdb.deOfferSetup == false, "new characters start without it")
	-- a reload on the Helpers step comes back there (the step count moved)
	local n4, M4, P4, QS4 = boot({ enchanter = true })
	P4:QuickSetup(); M4.runTimers(); QS4:Go(HELPERS); M4.runTimers()
	M4.fire("PLAYER_LOGOUT")
	-- (by design since 2.0.0-beta36, the beta35 audit's BS35-02: the record keeps the step's key)
	check(type(n4.cdb.quickResume) == "table" and n4.cdb.quickResume.at == "helpers", "a reload keeps the Helpers step")
end

------------------------------------------------------------------------
-- 3. One window at a time: What's New
------------------------------------------------------------------------
do
	-- a player updating (2.0.0 over 1.12.4) opens Quick Setup before their bags: What's New waits
	local n, M, P, QS = boot({ version = "2.0.0", seen = "1.12.4" })
	check(n.WhatsNew:Pending() and not wnShown() and not n.Window.main.frame:IsShown(), "(setup) What's New is due at the first bag-open")
	P:QuickSetup(); tick(M)
	check(QS:IsOpen() and n.Window.main.frame:IsShown() and not wnShown() and n.WhatsNew:Pending(), "Quick Setup opened the bags: What's New waits (it opened over it until now)")
	QS:Exit(); M.runTimers()
	check(not wnShown(), "not when Quick Setup closes")
	reopen(n, M)
	check(wnShown(), "the next time the bags open, it comes")
	check((n.errors or 0) == 0, "no errors")
	-- with What's New open the enchanter offer waits; it comes the next time the bags open after
	local n2, M2 = boot({ version = "2.0.0", seen = "1.12.4", enchanter = true })
	n2.Window:Show(); tick(M2)
	check(wnShown() and not offerShown() and n2.Disenchant.offeredThisSession == nil, "the first bag-open after the update: What's New, and the offer waits (both opened until now)")
	n2.WhatsNew:Close(); M2.runTimers()
	reopen(n2, M2)
	check(not wnShown() and offerShown(), "What's New closed: the next bag-open brings the offer")
	-- What's New opening by itself puts away an offer showing, unanswered
	local n3, M3 = boot({ version = "2.0.0", seen = "1.12.4", enchanter = true })
	check(n3.Disenchant:Offer() == true and offerShown(), "(setup) the offer showing")
	n3.WhatsNew:Check(); M3.runTimers()
	check(wnShown() and not offerShown() and n3.Disenchant.offeredThisSession == nil, "What's New opened by itself: the offer steps aside, unanswered")
	-- the What's New button (by hand) while Quick Setup is open: it opens, as asked
	local n4, M4, P4, QS4 = boot({ version = "2.0.0", seen = "1.12.4" })
	P4:QuickSetup(); tick(M4)
	n4.WhatsNew:ShowLatest(); M4.runTimers()
	check(QS4:IsOpen() and wnShown(), "opened by hand, What's New opens while Quick Setup is open")
	for _, x in ipairs({ n2, n3, n4 }) do check((x.errors or 0) == 0, "no errors") end
end

------------------------------------------------------------------------
-- 4. The last page: the addons BagSmith is working with
------------------------------------------------------------------------
do
	local cases = {
		{ o = {}, want = "You can return to Quick Setup anytime from Settings." },
		{ o = { ah = true }, want = "BagSmith is working with Auctionator. / You can return to Quick Setup anytime from Settings." },
		{ o = { ah = true, pawn = true }, want = "BagSmith is working with Auctionator and Pawn. / You can return to Quick Setup anytime from Settings." },
		{ o = { ah = true, it = true, pawn = true }, want = "BagSmith is working with Auctionator, ItemTree and Pawn. / You can return to Quick Setup anytime from Settings." },
		{ o = { it = true }, want = "BagSmith is working with ItemTree. / You can return to Quick Setup anytime from Settings." },
	}
	for _, c in ipairs(cases) do
		local n, M, P, QS = boot(c.o)
		P:QuickSetup(); M.runTimers()
		QS:Go(#QS.STEPS + 1); M.runTimers()
		local got = lines(QS)
		check(got == c.want, "the last page: " .. got)
		check((n.errors or 0) == 0, "no errors")
	end
	-- a registered price source in use is named as Settings names it
	local n, M, P, QS = boot()
	BagSmith.API.RegisterPriceSource("Shop Prices", "shop", function() return 10 end)
	P:QuickSetup(); M.runTimers()
	QS:Go(#QS.STEPS + 1); M.runTimers()
	check(lines(QS) == "BagSmith is working with Shop Prices. / You can return to Quick Setup anytime from Settings.", "a registered source: " .. lines(QS))
	-- with an imported profile: that line first
	local n2, M2, P2, QS2 = boot({ ah = true })
	P2:QuickSetup(); M2.runTimers()
	QS2.importedName = "Shared"; QS2:Go(#QS2.STEPS + 1); M2.runTimers()
	check(lines(QS2) == "You're using your imported profile, Shared. / BagSmith is working with Auctionator. / You can return to Quick Setup anytime from Settings.", "after an import: " .. lines(QS2))   -- (by design since 2.3.0-beta1: the plain-words pass, batch 9 #2)
end

------------------------------------------------------------------------
-- 5. The notes and the version
------------------------------------------------------------------------
do
	local cl = slurp("BagSmith/CHANGELOG.md")
	check(cl:find("Quick Setup has a Helpers step", 1, true) ~= nil, "the CHANGELOG says the Helpers step")
	check(cl:find("one window at a time", 1, true) ~= nil, "and one window at a time")
	for _, f in ipairs({ "BagSmith/CHANGELOG.md", "BagSmith/Frames/QuickSetup.lua", "BagSmith/Frames/WhatsNew.lua", "BagSmith/Core/Disenchant.lua" }) do
		check(not slurp(f):find("\226\128\148", 1, true), f .. ": no em dashes")
	end
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta36: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 35 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta35 or later, with a date")
end
