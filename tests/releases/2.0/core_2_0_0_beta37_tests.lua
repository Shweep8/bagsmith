-- ======== 2.0.0-beta37 (Shweep, 3 Dec: "Build", on the plan answering the audit of beta36) ========
-- The audit of beta36: "keep in beta until the exact final build passes the native Forever checks"; BS35-01 to 03 pass
-- their rechecks; one new finding, confirmed first by rerunning the auditor's probe on the audited build:
--   BS36-01 (Low): a What's New card opened by hand could be treated as one that opened by itself. With a release
--     unread, opening the bags ran WN:Check, which opened the shown card again and marked it as opened by itself (since
--     beta36), so Quick Setup put it away. Criterion: do not let the automatic check take over a visible card opened by
--     hand. Now WN:Check does nothing while the card is showing, however it opened (the guard the auditor tried on a
--     copy). The older re-open, which put the card back on the unread release's notes whatever the player had open, goes
--     with it.
-- The auditor's probe (docs/plugins/audit-2.0.0-beta36/manual-whats-new.lua in the dev kit) is adapted there as
-- manual-whats-new-b37.lua; its cases are here too, from the same setups.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local function boot(o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	_G.Auctionator, _G.BlackthornesTS_API, _G.TSM_API, _G.ItemTreeAPI, _G.PawnShouldItemLinkHaveUpgradeArrow = nil, nil, nil, nil, nil
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice, _G.BagSmithDisenchantOffer = nil, nil, nil
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = o.seen or "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	local n = M.loadAddon("BagSmith")
	_G.IsSpellKnown = o.enchanter and function(id) return id == n.Disenchant.SPELL_ID end or nil
	n.version = o.version or "2.0.0"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false)
	for _ = 1, 4 do M.runTimers() end
	return n, M, n.SettingsPanel, n.QuickSetup
end
local function tick(M) for _ = 1, 4 do M.runTimers() end end
local function wnShown() local f = _G.BagSmithWhatsNew; return f ~= nil and f:IsShown() and true or false end
local function offerShown() local f = _G.BagSmithDisenchantOffer; return f ~= nil and f:IsShown() and true or false end
local function reopen(n, M) n.Window:Hide(); M.runTimers(); n.Window:Show(); tick(M) end
local function tab() local f = _G.BagSmithWhatsNew; return f and f.entries and f.entries[f.sel] and f.entries[f.sel].primary.v end

------------------------------------------------------------------------
-- 1. BS36-01: a card opened by hand stays by hand
------------------------------------------------------------------------
do
	-- the auditor's case: an unread release, the bags closed, What's New by hand, the bags opened, Quick Setup
	local n, M, P, QS = boot({ enchanter = true, seen = "1.12.4" })
	check(n.WhatsNew:Pending() and not wnShown() and not n.Window.main.frame:IsShown(), "(setup) a release unread, the bags closed")
	n.WhatsNew:ShowLatest(); tick(M)
	check(wnShown() and not n.WhatsNew.auto, "(setup) What's New opened by hand")
	n.Window:Show(); tick(M)
	check(wnShown() and not n.WhatsNew.auto and not offerShown(), "fixed: the bags opened: still by hand (it was marked as opened by itself); the offer waits")
	P:QuickSetup(); tick(M)
	check(QS:IsOpen() and wnShown() and BagSmithDB.whatsNewSeen == "1.12.4", "fixed: Quick Setup opened: the card stays (it was put away); nothing marked seen")
	n.WhatsNew:Close(); tick(M)
	check(not wnShown() and BagSmithDB.whatsNewSeen == "2.0.0" and not n.WhatsNew:Pending(), "closed: seen, as before")
	QS:Exit(); tick(M); reopen(n, M)
	check(not wnShown() and offerShown(), "the next bag-open: no What's New (read), the offer")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the older re-open: the player on another release's tab, the bags opened: the card stays where they are
	local n, M = boot({ seen = "1.12.4" })
	n.WhatsNew:ShowLatest(); tick(M)
	local first = tab()
	n.WhatsNew:Select(2); tick(M)
	local second = tab()
	check(first == "2.0.0" and second ~= nil and second ~= first, "(setup) by hand, on another release's notes (" .. tostring(second) .. ")")
	n.Window:Show(); tick(M)
	check(wnShown() and tab() == second, "the bags opened: the card keeps the tab the player is on (it went back to 2.0.0)")
	reopen(n, M)
	check(tab() == second and not n.WhatsNew.auto, "again: the same")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- an automatic card: the bags opened again while it shows: not opened again, still automatic, still put away by
	-- Quick Setup, and back at the next bag-open after
	local n, M, P, QS = boot({ enchanter = true, seen = "1.12.4" })
	n.Window:Show(); tick(M)
	check(wnShown() and n.WhatsNew.auto == true, "(setup) What's New opened by itself")
	n.WhatsNew:Select(2); tick(M)
	local second = tab()
	reopen(n, M)
	check(wnShown() and n.WhatsNew.auto == true and tab() == second, "the bags opened again: the card stays as it is, on the player's tab")
	P:QuickSetup(); tick(M)
	check(not wnShown() and n.WhatsNew:Pending(), "Quick Setup: an automatic card put away, unread (beta36's fix kept)")
	QS:Exit(); tick(M); reopen(n, M)
	check(wnShown() and not offerShown(), "back at the next bag-open, before the offer")
	n.WhatsNew:Close(); tick(M); reopen(n, M)
	check(offerShown(), "then the offer")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the card closed: the automatic opening works as before
	local n, M = boot({ seen = "1.12.4" })
	n.WhatsNew:ShowLatest(); tick(M)
	check(n.WhatsNew:Withdraw() == false and wnShown(), "(setup) by hand, showing: nothing to put away")
	_G.BagSmithWhatsNew:Hide(); tick(M)
	n.Window:Show(); tick(M)
	check(wnShown() and n.WhatsNew.auto == true, "hidden without being closed (unread), the next bag-open opens it by itself")
	-- nothing unread: by hand, through the bags and Quick Setup, it stays by hand (the auditor's control)
	local n2, M2, P2, QS2 = boot({ enchanter = true, seen = "2.0.0" })
	check(not n2.WhatsNew:Pending(), "(setup) nothing unread")
	n2.WhatsNew:ShowLatest(); tick(M2); n2.Window:Show(); tick(M2); P2:QuickSetup(); tick(M2)
	check(QS2:IsOpen() and wnShown() and not n2.WhatsNew.auto, "nothing unread: it stays by hand through the bags and Quick Setup")
	for _, x in ipairs({ n, n2 }) do check((x.errors or 0) == 0, "no errors") end
end

------------------------------------------------------------------------
-- 2. The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	-- (by design since 2.0.0-beta38: the version moves on; this build's set pins it and its date)
	-- (by design since 2.0.0: the release itself, 2.0.0 with no beta mark, is later than any beta)
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	local v = (toc:find("\n## Version: 2%.0%.0\n") or (toc:find("\n## Version: 2%.0%.[1-9]") or toc:find("\n## Version: 2%.[1-9]") or toc:find("\n## Version: [3-9]%."))) and math.huge or tonumber(toc:match("\n## Version: 2%.0%.0%-beta(%d+)\n") or "0")
	check(v >= 37 and toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "the TOC is 2.0.0-beta37 or later, with a date")
	check(not slurp("BagSmith/Frames/WhatsNew.lua"):find("\226\128\148", 1, true), "no em dashes")
end
