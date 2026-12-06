-- ======== 2.0.0-beta36 (Shweep, 3 Dec: "Your picks are fine - but as to #2 just above we can let them know while we
-- may not ask again they can always still turn it on in settings anytime, build") ========
-- The answer to the audit of beta35 ("keep in beta"), each finding confirmed first by rerunning the auditor's probe on
-- the audited build, with their criteria:
--   BS35-01 (Medium): Next could record an opt-out for a switch the player never saw. The rows were chosen when the step
--     was drawn, Next asked again whether the character can disenchant, and nothing drew the step again when its spells
--     changed. Criterion: only record the answer for a switch drawn for this visit, or redraw on the spell events and
--     make a newly visible switch reviewable before Next; make the consequence of leaving it off clear on the page; keep
--     coverage for Skip, import, close and a visible switch left off. Now: the answer goes by the rows drawn, the step is
--     drawn again when the spells change (if what it shows would), and its line says what leaving it off means, with his
--     addition.
--   BS35-02 (Low): an in-progress beta34 setup resumed at the wrong step on beta35 (step numbers moved). Criterion: stable
--     step IDs or a migration; remap or discard old references explicitly; test resume from both sides of the inserted
--     page and from Done. Now: the record keeps step keys, and one in the numbered shape brings Quick Setup back on its
--     first page (his pick).
--   BS35-03 (Low): a What's New that opened by itself stayed beside Quick Setup opened by hand. Criterion: hide the
--     automatic card without marking it seen and let it return at the next bag-open, or narrow the wording. Now the
--     first (his pick, A).
-- The auditor's probe (docs/plugins/audit-2.0.0-beta35/onboarding-probes.lua in the dev kit, which asserts the defects)
-- is adapted there as onboarding-probes-b36.lua; its cases are here too, from the same setups.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
-- o: new, enchanter, warlock, version, seen, cdb, profile, reload
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	M.greetNew = o.new and true or nil
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API, _G.ItemTreeAPI, _G.PawnShouldItemLinkHaveUpgradeArrow = nil, nil, nil, nil, nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice, _G.BagSmithDisenchantOffer = nil, nil, nil
	if o.new then _G.BagSmithDB = nil
	else _G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = o.profile or { skin = "modern" } }, whatsNewSeen = o.seen or "2.0.0" } end
	_G.BagSmithCharDB = o.cdb or { version = 1, firstSeen = {} }
	if o.warlock then _G.UnitClass = function() return "Warlock", "WARLOCK" end end
	local n = M.loadAddon("BagSmith")
	_G.IsSpellKnown = o.enchanter and function(id) return id == n.Disenchant.SPELL_ID end or nil
	if o.version then n.version = o.version end
	if o.before then o.before(n, M) end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", not o.reload, o.reload or false)
	for _ = 1, 4 do M.runTimers() end
	return n, M, n.SettingsPanel, n.QuickSetup
end
local function tick(M) for _ = 1, 4 do M.runTimers() end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(shown(P, pool)) do if w.key == key then return w end end end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = (w.text.text:gsub("\n", " ")) end; return t end
local function has(list, s) for _, x in ipairs(list) do if x == s then return true end end return false end
local function offerShown() local f = _G.BagSmithDisenchantOffer; return f ~= nil and f:IsShown() and true or false end
local function wnShown() local f = _G.BagSmithWhatsNew; return f ~= nil and f:IsShown() and true or false end
local function reopen(n, M) n.Window:Hide(); M.runTimers(); n.Window:Show(); tick(M) end
local function learn(n) _G.IsSpellKnown = function(id) return id == n.Disenchant.SPELL_ID end end
local HELPERS = 14   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth, Helpers the eleventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Helpers the twelfth, after Auto Size)   -- (by design since 2.3.0-beta5: Helpers the fourteenth, with Pinned Sections, Frame Weight and Junk & Unusable in, Finishing Touches out)
local LOOT_LINE = "When your bags are too full for your loot, the Loot Helper shows ways to make room, then picks up the rest."
local DE_LINE = "The Disenchant Helper lists the gear in your bags you could disenchant and takes you through it one click at a time."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 6 #3)
local OFF_LINE = "If you leave it off, BagSmith won't ask again on this character, but you can turn it on in Settings anytime."

------------------------------------------------------------------------
-- 1. BS35-01: the answer goes by the switch on the page
------------------------------------------------------------------------
do
	-- the auditor's case: Helpers open before Disenchant is known; the spell learned and the events fired
	local n, M, P, QS = boot()
	P:QuickSetup(); tick(M); QS:Go(HELPERS); tick(M)
	check(row(P, "check", "deEnabled") == nil and QS.drawn.makeRoom and not QS.drawn.deEnabled, "(setup) no Enchanting: no switch, and the step knows it drew none")
	learn(n)
	check(n.Disenchant:Known(), "(setup) the spell learned")
	M.fire("SPELLS_CHANGED"); M.fire("SKILL_LINES_CHANGED"); tick(M)
	check(row(P, "check", "deEnabled") ~= nil and QS.drawn.deEnabled, "fixed: the step is drawn again, and the switch is there to see before Next")
	check(has(texts(P), LOOT_LINE .. " " .. DE_LINE .. " " .. OFF_LINE), "and the line says what leaving it off means: " .. table.concat(texts(P), " / "))
	QS:Next(); tick(M)
	check(n.cdb.deOfferSetup == true, "the switch seen and left off: that is the answer (as before for a switch in view)")
	QS:Exit(); tick(M); reopen(n, M)
	check(not offerShown() and (n.errors or 0) == 0, "no offer after; no errors")
end
do
	-- the defect's own condition: the spell known with nothing to redraw on, so the switch was never drawn
	local n, M, P, QS = boot()
	P:QuickSetup(); tick(M); QS:Go(HELPERS); tick(M)
	learn(n)
	QS:Next(); tick(M)
	check(QS.step == HELPERS + 1 and n.cdb.deOfferSetup == false, "fixed: no switch on the page, Next answers nothing (it answered \"left off\")")
	QS:Exit(); tick(M); reopen(n, M)
	check(offerShown(), "and the offer comes the next time the bags open")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- SKILL_LINES_CHANGED alone redraws too
	local n, M, P, QS = boot()
	P:QuickSetup(); tick(M); QS:Go(HELPERS); tick(M)
	learn(n); M.fire("SKILL_LINES_CHANGED"); tick(M)
	check(row(P, "check", "deEnabled") ~= nil, "SKILL_LINES_CHANGED alone draws it again")
	-- the spell lost with the switch in view: the step drawn again without it, and Next answers nothing
	_G.IsSpellKnown = nil
	M.fire("SPELLS_CHANGED"); tick(M)
	check(row(P, "check", "deEnabled") == nil and not QS.drawn.deEnabled, "the spell gone: drawn again without the switch")
	check(not has(texts(P), LOOT_LINE .. " " .. DE_LINE .. " " .. OFF_LINE) and has(texts(P), LOOT_LINE), "and the line without its Disenchant Helper sentences")
	QS:Next(); tick(M)
	check(n.cdb.deOfferSetup == false, "Next answers nothing")
end
do
	-- drawn again only when what the step shows would change, and only on a step with rows for some characters
	local n, M, P, QS = boot({ enchanter = true })
	P:QuickSetup(); tick(M); QS:Go(HELPERS); tick(M)
	local refreshes = 0
	local real = P.Refresh
	P.Refresh = function(self, ...) refreshes = refreshes + 1; return real(self, ...) end
	M.fire("SPELLS_CHANGED"); M.fire("SKILL_LINES_CHANGED"); tick(M)
	check(refreshes == 0, "the spells changed but not what the step shows: not drawn again (" .. refreshes .. ")")
	QS:Go(3); tick(M); refreshes = 0
	_G.IsSpellKnown = nil; M.fire("SPELLS_CHANGED"); tick(M)
	check(refreshes == 0, "on a step without such rows: not drawn again")
	-- closed on the Helpers step, the switch drawn: the spell lost then draws nothing
	learn(n); QS:Go(HELPERS); tick(M)
	check(QS.drawn.deEnabled, "(setup) back on Helpers, the switch drawn")
	QS:Exit(); tick(M); refreshes = 0
	_G.IsSpellKnown = nil; M.fire("SPELLS_CHANGED"); tick(M)
	check(refreshes == 0 and not QS:IsOpen(), "Quick Setup closed: nothing drawn")
	P.Refresh = real
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a visible switch left off (kept), and the answer only for the step in hand
	local n, M, P, QS = boot({ enchanter = true })
	P:QuickSetup(); tick(M); QS:Go(HELPERS); tick(M)
	check(row(P, "check", "deEnabled") ~= nil and has(texts(P), LOOT_LINE .. " " .. DE_LINE .. " " .. OFF_LINE), "an enchanter: the switch and the line with what leaving it off means")
	QS:Back(); tick(M)
	check(QS.step == HELPERS - 1 and not QS.drawn.deEnabled, "(Back: the step in hand is Finishing Touches)")
	QS:Next(); tick(M)
	check(QS.step == HELPERS and n.cdb.deOfferSetup == false, "Next on Finishing Touches answers nothing (Helpers was drawn before, but is not the step left)")
	QS:Next(); tick(M)
	check(n.cdb.deOfferSetup == true, "Next on Helpers, the switch in view and off: answered")
	-- Skip, import and close answer nothing
	local n2, M2, P2, QS2 = boot({ enchanter = true })
	P2:QuickSetup(); tick(M2); QS2:Go(HELPERS); tick(M2); QS2:Skip(); tick(M2)
	check(n2.cdb.deOfferSetup == false, "Skip Step: nothing")
	local n3, M3, P3, QS3 = boot({ enchanter = true })
	P3:QuickSetup(); tick(M3); QS3:Go(HELPERS); tick(M3)
	n3.ShareWindow = function() end
	QS3:Import(); n3.ShareWindowImported("Default"); tick(M3)
	check(QS3.step == #QS3.STEPS + 1 and n3.cdb.deOfferSetup == false, "an import from the step: to the last page, nothing answered")
	local n4, M4, P4, QS4 = boot({ enchanter = true })
	P4:QuickSetup(); tick(M4); QS4:Go(HELPERS); tick(M4); P4:Hide(); tick(M4)
	check(n4.cdb.deOfferSetup == false, "closed on the step: nothing")
	-- no Enchanting and not a warlock: the line is the Loot Helper's alone
	local n5, M5, P5, QS5 = boot()
	P5:QuickSetup(); tick(M5); QS5:Go(HELPERS); tick(M5)
	check(has(texts(P5), LOOT_LINE) and not has(texts(P5), LOOT_LINE .. " " .. DE_LINE .. " " .. OFF_LINE), "without Enchanting: no sentence about the Disenchant Helper")
	for _, x in ipairs({ n, n2, n3, n4, n5 }) do check((x.errors or 0) == 0, "no errors") end
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- the longest line (an enchanting warlock) still fits the room a step has
	local n, M, P, QS = boot({ enchanter = true, warlock = true, profile = { skin = skin } })
	P:QuickSetup(); tick(M); QS:Go(HELPERS); tick(M)
	local room = 520 - (skin == "classic" and 66 or 50) - 46
	local h = P.frame.child:GetHeight()
	check(h <= room, skin .. ": the Helpers step with its longest line (" .. h .. ") fits the room it has, " .. room)
	check(QS.HELPERS.deOff == OFF_LINE and not OFF_LINE:find("\226\128\148", 1, true), skin .. ": the words, his addition included; no dashes")
end

------------------------------------------------------------------------
-- 2. BS35-02: the reload record by the steps' keys
------------------------------------------------------------------------
do
	local n, M, P, QS = boot()
	local keys = {}
	for i, st in ipairs(QS.STEPS) do keys[i] = st.key end
	check(table.concat(keys, ",") == "skin,view,windows,autosize,sections,pinned,icons,weight,junk,tabs,position,collapsible,combat,helpers,more", "every step has a key: " .. table.concat(keys, ","))   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": twelve steps, Combat the tenth, Helpers the eleventh)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: Auto Size's, autosize)   -- (by design since 2.3.0-beta5: fifteen steps, the last page the sixteenth; pinned, weight and junk in, touches out)
	check(QS.KeyOf(0) == "welcome" and QS.KeyOf(#QS.STEPS + 1) == "done" and QS.IndexOf("welcome") == 0 and QS.IndexOf("done") == #QS.STEPS + 1 and QS.IndexOf("helpers") == HELPERS and QS.IndexOf("nope") == nil,
		"the first and the last page have keys too; an unknown key is no step")
end
-- both sides of Helpers, Helpers itself, the first and the last page
for _, at in ipairs({ 0, HELPERS - 1, HELPERS, HELPERS + 1, 16 }) do   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": the last page is the thirteenth, and the step before Helpers is Combat)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the last page is the fourteenth)   -- (by design since 2.3.0-beta5: fifteen steps, the last page the sixteenth; pinned, weight and junk in, touches out)
	local n, M, P, QS = boot({ enchanter = true })
	P:QuickSetup(); tick(M); QS:Go(at); tick(M)
	QS.picked = { [1] = true, [HELPERS - 1] = true }
	M.fire("PLAYER_LOGOUT")
	local kept = BagSmithCharDB.quickResume
	local fields = {}
	for k in pairs(kept) do fields[#fields + 1] = k end
	table.sort(fields)
	local want = at == 0 and "welcome" or (at == 16 and "done" or QS.STEPS[at].key)   -- (by design since 2.1.0-beta1, Shweep: "update Quick Setup w/ Combat Fading and Clicks in Combat": the last page is the thirteenth, and the step before Helpers is Combat)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: the fourteenth)   -- (by design since 2.3.0-beta5: fifteen steps, the last page the sixteenth; pinned, weight and junk in, touches out)
	check(table.concat(fields, ",") == "at,done" and kept.at == want and table.concat(kept.done, ",") == "skin,combat", "kept on " .. want .. ": the step's key and the keys gone through (" .. tostring(kept.at) .. ")")
	local n2, M2, P2, QS2 = boot({ reload = true, enchanter = true, cdb = BagSmithCharDB })
	check(QS2:IsOpen() and QS2.step == at and QS2.picked[1] and QS2.picked[HELPERS - 1] and not QS2.picked[HELPERS], "after the reload: on " .. want .. ", the same steps marked")
	check(BagSmithCharDB.quickResume == false and (n2.errors or 0) == 0, "used once; no errors")
end
do
	-- the auditor's case: what beta34 wrote (A Few More as step 10; Done as 11 with 10 marked), on this build
	for _, old in ipairs({ { step = 10, picked = {} }, { step = 11, picked = { 10 } }, { step = 4, picked = { 1, 3 } } }) do
		local n, M, P, QS = boot({ reload = true, enchanter = true, cdb = { version = 1, firstSeen = {}, quickResume = old } })
		check(QS:IsOpen() and QS.opened == "resume" and QS.step == 0 and next(QS.picked) == nil, "fixed: a numbered record (step " .. old.step .. ") brings Quick Setup back on its first page, nothing marked")
		QS:Next(); tick(M)
		check(QS.step == 1 and n.cdb.deOfferSetup == false, "and Start goes to the first step; nothing answered")
	end
	-- what loads: the keyed shape as written; the numbered shape as the first page; anything else nowhere
	local function loaded(v)
		package.loaded.mock = nil
		local M = require("mock")
		_G.BagSmithCharDB = { version = 1, firstSeen = {}, quickResume = v }
		_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.0.0" }
		local n = M.loadAddon("BagSmith")
		M.fire("ADDON_LOADED", "BagSmith")
		return BagSmithCharDB.quickResume
	end
	local ok = loaded({ at = "helpers", done = { "skin", "touches" } })
	check(type(ok) == "table" and ok.at == "helpers" and table.concat(ok.done, ",") == "skin,touches", "the keyed shape loads as written")
	local odd = loaded({ at = "more", done = { "skin", 3, "Bad Key", ("x"):rep(30), "view" }, step = 4, extra = true })
	check(type(odd) == "table" and odd.at == "more" and table.concat(odd.done, ",") == "skin,view" and odd.step == nil and odd.extra == nil, "what is not a key is dropped; nothing else is kept")
	local old = loaded({ step = 7, picked = { 1, 2 } })
	check(type(old) == "table" and old.at == "welcome" and #old.done == 0, "the numbered shape: the first page, nothing marked")
	for _, bad in ipairs({ "helpers", 3, true, {}, { at = 3 }, { at = "Helpers" }, { step = 0 / 0 }, { step = "3" }, { done = { "skin" } } }) do
		check(loaded(bad) == false, "damaged (" .. type(bad) .. "): nowhere to come back to")
	end
	-- a key this version does not have (a later version's step, after a rollback): the first page; unknown marks dropped
	local n, M, P, QS = boot({ reload = true, cdb = { version = 1, firstSeen = {}, quickResume = { at = "someday", done = { "skin", "someday" } } } })
	check(QS:IsOpen() and QS.step == 0 and QS.picked[1] and next(QS.picked, 1) == nil, "an unknown step: the first page; the marks it knows kept")
end

------------------------------------------------------------------------
-- 3. BS35-03: Quick Setup puts away a What's New that opened by itself
------------------------------------------------------------------------
do
	-- the auditor's case: an upgrader opens their bags (What's New by itself; the offer waits), then Quick Setup by hand
	local n, M, P, QS = boot({ enchanter = true, seen = "1.12.4", version = "2.0.0" })
	n.Window:Show(); tick(M)
	check(wnShown() and not offerShown() and n.WhatsNew.auto == true, "(setup) What's New opened by itself; the offer waits")
	P:QuickSetup(); tick(M)
	check(QS:IsOpen() and not wnShown() and not offerShown(), "fixed: Quick Setup opened: What's New is put away (both showed)")
	check(BagSmithDB.whatsNewSeen == "1.12.4" and n.WhatsNew:Pending(), "unread: not marked seen, still due")
	QS:Exit(); tick(M)
	check(not wnShown(), "not when Quick Setup closes")
	reopen(n, M)
	check(wnShown() and not offerShown(), "the next time the bags open, What's New again")
	n.WhatsNew:Close(); tick(M)
	check(BagSmithDB.whatsNewSeen == "2.0.0" and not n.WhatsNew:Pending() and n.WhatsNew.auto == nil, "closed: seen")
	reopen(n, M)
	check(offerShown(), "then the offer")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- opened by hand, it stays when Quick Setup opens
	local n, M, P, QS = boot({ seen = "1.12.4", version = "2.0.0" })
	n.WhatsNew:ShowLatest(); tick(M)
	check(wnShown() and not n.WhatsNew.auto, "(setup) What's New opened by hand")
	P:QuickSetup(); tick(M)
	check(QS:IsOpen() and wnShown(), "Quick Setup leaves one opened by hand")
	-- opened by itself, then again by hand: it is the player's now
	local n2, M2, P2, QS2 = boot({ seen = "1.12.4", version = "2.0.0" })
	n2.Window:Show(); tick(M2)
	n2.WhatsNew:ShowLatest(); tick(M2)
	P2:QuickSetup(); tick(M2)
	check(QS2:IsOpen() and wnShown(), "opened by itself, then asked for by hand: it stays")
	check(n.WhatsNew:Withdraw() == false and wnShown(), "Withdraw with a card opened by hand: nothing put away")
	for _, x in ipairs({ n, n2 }) do check((x.errors or 0) == 0, "no errors") end
end
do
	-- an update that opens the card by itself: put away, its notes count as unread again
	local n, M, P, QS = boot({ seen = "2.0.0", version = "2.0.1", before = function(n)
		table.insert(n.WhatsNew.ENTRIES, 1, { v = "2.0.1", heading = "BagSmith 2.0.1", opens = true, items = { "A fixture update." } })
	end })
	check(n.WhatsNew:UnseenOpener() ~= nil, "(setup) an update that opens the card, unread")
	n.Window:Show(); tick(M)
	check(wnShown() and n.WhatsNew:UnseenOpener() == nil and n.WhatsNew.autoOpener ~= nil, "(setup) it opened on its notes, which count as read")
	P:QuickSetup(); tick(M)
	check(not wnShown() and n.WhatsNew:UnseenOpener() ~= nil and n.WhatsNew:Pending(), "Quick Setup: put away, and its notes unread again")
	QS:Exit(); tick(M); reopen(n, M)
	check(wnShown(), "back at the next bag-open")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. The notes and the version
------------------------------------------------------------------------
do
	local cl = slurp("BagSmith/CHANGELOG.md"):gsub("\n  ", " ")
	check(cl:find("so BagSmith won't ask about it again on that character, but you can turn it on in Settings anytime", 1, true) ~= nil, "the CHANGELOG says it can be turned on in Settings anytime")
	for _, f in ipairs({ "BagSmith/CHANGELOG.md", "BagSmith/Frames/QuickSetup.lua", "BagSmith/Frames/WhatsNew.lua", "BagSmith/Core/Settings.lua" }) do
		check(not slurp(f):find("\226\128\148", 1, true), f .. ": no em dashes")
	end
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta37: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 36 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta36 or later, with a date")
end
