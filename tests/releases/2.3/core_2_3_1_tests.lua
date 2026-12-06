-- ======== 2.3.1 (Shweep, 6 Dec: "approve production then with this added") ========
-- The production build: 2.3.1-beta2 plus Auto Height's tradeoff line and the version. The line, his ask after beta2
-- tested well ("add a warning that auto height will cause some window to change size under your mouse when swapping in
-- and out of travel mode (icon) ... a pro and con kinda thing"; "use same red warning text in both settings nad quick
-- setup"; "just like tabs reminder warning the icon should be there"; "a tad shorter"; "that line needs to speak to
-- heigh"): under Auto Height's help, in the Tabs page's reminder red, the Travel Mode signpost after its name, in
-- Settings and in Quick Setup's Auto Size step, which drops its "Find these later" line for the room (Windows, the step
-- above, says it). No What's New card (a hotfix): the 2.3 card still leads. This set pins the 2.3.1 section, What's
-- New, the version and the line as the release ships them; the fixes are pinned by the 2.3.1-beta sets.
-- In the game: beta2 "yep that worked" (his words); the line itself seen in a mockup, not in the game. Not audited.

local function plain(s) return (tostring(s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")) end
local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local LINE = "Your bags change height when you switch Travel Mode or open the bag bar, so buttons can shift under your pointer. That's the tradeoff for always fitting your items."
local function boot(skin, seen, version, prof)
	package.loaded.mock = nil
	local M = require("mock")
	-- as the game measures text: color codes take no room, an icon its own size
	local function bare(t) t = tostring(t or ""); t = t:gsub("|T[^|]*|t", "\0\0"); t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""); return t end
	local fs0 = M.fs
	M.fs = function(...) local f = fs0(...); f.GetStringWidth = function(self) return #bare(self.text) * 6 end
		f.GetStringHeight = function(self) local w = self.width or 300; return 14 * math.max(1, math.ceil(#bare(self.text) * 6 / math.max(w, 1))) end; return f end
	local p = { skin = skin or "modern", sizeMode = "auto", autoWidth = true, autoHeight = true }
	for k, v in pairs(prof or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = seen or "2.3.0" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if version then n.version = version end
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M
end

------------------------------------------------------------------------
-- The changelog's 2.3.1 section, as the release ships it
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	check(log:sub(1, 10) == "## 2.3.1\n\n" or ((function() local a, b, c = log:match("^## (%d+)%.(%d+)%.(%d+)\n"); return a ~= nil and tonumber(a) * 1000000 + tonumber(b) * 1000 + tonumber(c) > 2003001 end)() and log:find("\n## 2.3.1\n\n", 1, true) ~= nil),
		"the changelog opens with 2.3.1, or with a later release above it")
	local top = ("\n" .. log):match("\n## 2%.3%.1\n(.-)\n## 2%.3%.0\n")
	check(top ~= nil, "the changelog has 2.3.1, right above 2.3.0")
	top = "\n" .. (top or "")
	local h, fx = top:find("\n%*Heads up:%*\n"), top:find("\nFixed:\n")
	check(h and fx and h < fx and not top:find("\nNew:\n") and not top:find("\nChanged:\n"), "Heads up, then Fixed")
	local entries = 0
	for _ in top:gmatch("\n%- ") do entries = entries + 1 end
	check(entries == 3, "three entries: one Heads up, two fixed (" .. entries .. ")")
	local long, dash = false, false
	for line in (top .. "\n"):gmatch("(.-)\n") do
		if #line > 116 then long = true end
		if line:find("\226\128\148") or line:find("\226\128\147") then dash = true end
	end
	check(not long and not dash, "no line over 116 characters, no em or en dashes")
	check(not log:find("## 2%.3%.1%-beta"), "one 2.3.1 section, no beta entries")
	local flat = top:gsub("\n  ", " ")
	check(flat:find("\n- *With Auto Height on, your bags now grow downward", 1, true) and flat:find("\n- Icons Across could show more icons in a row", 1, true)
		and flat:find("\n- Turning Travel Mode on or off could leave your bags the wrong height", 1, true), "its entries: Auto Height downward, Icons Across, Travel Mode's height")
end

------------------------------------------------------------------------
-- What's New: no 2.3.1 card; the 2.3 card still leads
------------------------------------------------------------------------
do
	local n = boot("modern", "2.3.0", "2.3.1")
	local WN = n.WhatsNew
	check((WN:Latest()[1] or {}).v == "2.3.0", "no 2.3.1 card: the 2.3 card still leads")
	check(not WN:Pending(), "someone already on 2.3.0 gets no pop-up from 2.3.1")
	local n2 = boot("modern", "2.2.1", "2.3.1")
	check(n2.WhatsNew:Pending() and n2.WhatsNew:UnseenReleases()[1].v == "2.3.0", "someone coming from 2.2.1 gets the 2.3 card")
	check((n.errors or 0) == 0 and (n2.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- Auto Height's tradeoff, in Settings and Quick Setup, both skins
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M = boot(skin)
	local P = n.SettingsPanel
	local c = P.REMINDER_COLOR
	local hex = ("%02x%02x%02x"):format(math.floor(c[1] * 255 + 0.5), math.floor(c[2] * 255 + 0.5), math.floor(c[3] * 255 + 0.5))
	check(P.AUTO.heightTradeoff == LINE, skin .. ": the line, as he settled it")
	local red = P.HeightHelp("")
	check(red:find("|cff" .. hex, 1, true) ~= nil and red:find("Travel Mode |T" .. P.SIGNPOST, 1, true) ~= nil and plain(red:gsub("|T[^|]*|t ?", "")) == "\n" .. LINE,
		skin .. ": in the Tabs page's reminder red, the signpost right after \"Travel Mode\"")
	-- Settings > Windows > Width & Height
	P:Show(); M.runTimers(); P:ShowPage("window"); M.runTimers(); P:SetQuery("auto height"); M.runTimers()
	local box
	for _, w in ipairs(P.pools.check or {}) do if w:IsShown() and w.key == "autoHeight" then box = w end end
	check(box and box.help.text == P.AUTO.heightCheck .. red, skin .. ": Settings: under Auto Height's help")
	P:SetQuery(""); M.runTimers()
	-- Quick Setup's Auto Size step
	local q = P.frame.quick; q:GetScript("OnClick")(q); M.runTimers()
	local QS = n.QuickSetup
	local at
	for i, st in ipairs(QS.STEPS) do if st.key == "autosize" then at = i end end
	QS:Go(at); M.runTimers()
	local card, where
	for _, w in ipairs(P.pools.pick or {}) do if w:IsShown() and w.key == "autoHeight" then card = w end end
	for _, w in ipairs(P.pools.text or {}) do if w:IsShown() and tostring(w.text.text):find("Find th", 1, true) then where = w end end
	check(card and card.help.text == P.AUTO.heightOn .. red, skin .. ": Quick Setup: under Auto Height's help, the same")
	check(where == nil, skin .. ": no \"Find these later\" line on the Auto Size step")
	local b = 0
	for _, pool in pairs(P.pools) do for _, w in ipairs(pool) do if w:IsShown() and w.rowY then b = math.max(b, w.rowY + (w:GetHeight() or 0)) end end end
	local room = 520 - (skin == "classic" and 34 or 50) - 46
	check(b <= room, skin .. ": and the step fits its page, Auto Height on (" .. b .. " of " .. room .. ")")
	-- the Windows step above it still says where
	local wi
	for i, st in ipairs(QS.STEPS) do if st.key == "windows" then wi = i end end
	QS:Go(wi); M.runTimers()
	where = nil
	for _, w in ipairs(P.pools.text or {}) do if w:IsShown() and tostring(w.text.text):find("Find these later in Settings > Windows", 1, true) then where = w end end
	check(where ~= nil, skin .. ": the Windows step still says where to find them")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = slurp("BagSmith/BagSmith.toc")
	local ver = toc:match("\n## Version: ([^\n]+)\n") or ""
	local a, b, c = ver:match("^(%d+)%.(%d+)%.(%d+)")
	local num = (tonumber(a) or 0) * 10000 + (tonumber(b) or 0) * 100 + (tonumber(c) or 0)
	check(num >= 20301, "the TOC's version is 2.3.1 or later: " .. ver)
	check(not ver:find("^2%.3%.1%-"), "and 2.3.1 has no beta mark: " .. ver)
	check(toc:find("\n## X%-Date: %d%d%d%d%-%d%d%-%d%d\n") ~= nil, "a release date")
	check(not toc:find("X%-BagSmith%-Dev"), "no development marker")
end
