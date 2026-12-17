-- ======== 2.0.0-beta22 (Shweep, 1 Dec): the candidate for 2.0 ========
-- His word: "think we are good w/ all our testing and ready to consider a prod build"; then "an audit may be prudent".
-- What the plan left for the candidate:
--   1. docs/COMPATIBILITY.md says BagSmith 2.0 is still API 1.2 (2.0 is the addon's release, not the API's major).
--   2. What compares versions, read before the bump to 2.0.0: What's New and the NEW tags compare x.y.z and x.y, a beta
--      counting as its release. These checks run them with the version as it will be at production (2.0.0), as the
--      beta is (2.0.0-beta22), and as the first patch would be (2.0.1).
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local function boot(seen)
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = seen }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	return n, M
end

------------------------------------------------------------------------
-- 1. Compatibility: BagSmith 2.0 provides API 1.2
------------------------------------------------------------------------
do
	local doc = slurp("docs/COMPATIBILITY.md")
	-- (by design since 2.0.0-beta31: BagSmith 2.0 provides API 1.3, which adds price sources; still a minor, not API 2.0)
	check(doc:find("## BagSmith 2.0 (API 1.3)", 1, true) ~= nil and doc:find("BagSmith 2.0 is a new release of the addon, and provides API 1.3: 1.2 with auction price sources added", 1, true) ~= nil,
		"COMPATIBILITY.md: BagSmith 2.0 provides API 1.3, an addition to 1.2")
	check(doc:find("**A new API major (API 2.0):**", 1, true) ~= nil and doc:find("**A new major (2.0):**", 1, true) == nil, "COMPATIBILITY.md: the rule for a new major names the API's major, not BagSmith 2.0")
	check(doc:find("\226\128\148") == nil, "COMPATIBILITY.md: no dashes")
	local n = boot("2.0.0")
	local major, minor = n.API:GetVersion()
	-- (by design since 2.0.0-beta31: 1.3)
	check(major == 1 and minor == 4, "the API reports 1.4 (" .. tostring(major) .. "." .. tostring(minor) .. ")")   -- (by design since 2.2.0-beta1: the API is 1.4, which adds upgrade sources; nothing before it changed)
end

------------------------------------------------------------------------
-- 2. What compares versions, at 2.0.0, at 2.0.0-beta22 and at 2.0.1
------------------------------------------------------------------------
for _, ver in ipairs({ "2.0.0", "2.0.0-beta22", "2.0.1" }) do
	-- a player coming from 1.12.3
	local n, M = boot("1.12.3")
	n.version = ver
	local WN = n.WhatsNew
	local latest = WN:Latest()
	check(latest[1] and latest[1].v:match("^2%.0") ~= nil, ver .. ": the newest card is 2.0's (" .. tostring(latest[1] and latest[1].v) .. ")")
	local rel = WN:UnseenReleases()
	check(#rel == 1 and rel[1].primary.v:match("^2%.0%.0") ~= nil and WN:Pending(), ver .. ": from 1.12.3, the 2.0 card is waiting, once")
	WN:MarkSeen()
	check(BagSmithDB.whatsNewSeen == (ver == "2.0.1" and "2.0.1" or "2.0.0") and #WN:UnseenReleases() == 0 and not WN:Pending(), ver .. ": seen, it does not open again (" .. tostring(BagSmithDB.whatsNewSeen) .. ")")
	-- a beta tester who saw it on a beta (a beta counts as its release, so seen is 2.0.0)
	n, M = boot("2.0.0")
	n.version = ver
	check(#n.WhatsNew:UnseenReleases() == 0 and not n.WhatsNew:Pending(), ver .. ": a beta tester who saw the 2.0 card on a beta does not get it again")
	-- the NEW tags: 2.0's, while the release is 2.0 (a patch, 2.0.1, still shows them, as 1.x patches did)
	local P = n.SettingsPanel
	-- (by design since 2.1.0-beta1: the shipped list is 2.1's, so under 2.0 it tags nothing, 2.0's rows nor 2.1's)
	check(P.NEW.release ~= "2.0" and P:InRelease("keys", "tabStyle") == false and P:InRelease("keys", "recentKeys") == false, ver .. ": Settings' NEW list is 2.4's, which tags nothing under 2.0")   -- (by design since 2.4.0-beta1: 2.4's list now)   -- (by design since 2.2.0-beta1: each release's NEW list replaces the last; it is 2.2's now)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.3's now; its own Dim Junk Look stands where 2.2's Hide the Free Slot Counts stood)   -- (by design since 2.3.0-beta2: Dim Junk as four cards, their key __dimJunk in place of dimJunkLook)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	-- Settings' footer names the running version as it is
	P:Show(); M.runTimers()
	check(P.frame.version and P.frame.version.text == "BagSmith " .. ver, ver .. ": Settings' footer says BagSmith " .. ver .. " (" .. tostring(P.frame.version and P.frame.version.text) .. ")")
	P:Hide()
	check((n.errors or 0) == 0, ver .. ": no errors")
end
-- and at 2.1.0 the 2.0 NEW tags are gone (a later release's own list replaces them)
do
	local n = boot("2.0.0")
	n.version = n.SettingsPanel.NEW.release .. ".0"   -- (by design since 2.7.1-beta2: checked at the release the list names, whichever it is; it was a number written here, changed with each release)   -- (by design since 2.5.0-beta18: 2.5's list now, checked at 2.5.0)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.3's now; checked at 2.3.0, the release that list is for)   -- (by design since 2.4.0-beta1: 2.4's now, checked at 2.4.0)
	check(n.SettingsPanel:InRelease("keys", "tabStyle") == false and n.SettingsPanel:InRelease("keys", "hideCleanBtn") == false and n.SettingsPanel:InRelease("keys", "hideSlotCounts") == false and n.SettingsPanel:InRelease("keys", "__dimJunk") == false and n.SettingsPanel:InRelease("keys", "recentKeys") == false and n.SettingsPanel:InRelease("keys", "allCombined") == false and next(n.SettingsPanel.NEW.keys) ~= nil and n.SettingsPanel:InRelease("keys", (next(n.SettingsPanel.NEW.keys))) == true, "at the list's own release, 2.0's to 2.5's NEW tags no longer show, and its own do")   -- (by design since 2.7.1-beta2: 2.5's All Tab Shows Combined is no longer on the list either; the list's own first key stands for its own)   -- (by design since 2.2.0-beta1: the release with the list is 2.2 now, and 2.1's Hide the Clean Up Button is no longer on it)   -- (by design since 2.1.0-beta1: 2.1's own, now that it has one)   -- (by design since 2.3.0-beta1: each release's NEW list replaces the last; it is 2.3's now)   -- (by design since 2.3.0-beta2: Dim Junk as four cards, their key __dimJunk in place of dimJunkLook)
end

local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("## Version: ([^\r\n]+)")
local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
check((beta and beta >= 22) or final, "the TOC is at 2.0.0-beta22 or later (the exact version is pinned in tests/run.lua)")
