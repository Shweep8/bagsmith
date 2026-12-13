-- ======== 2.5.0-beta32 (the revised release candidate): NEW on the Gamepad card ========
-- Shweep on beta31 (13 Dec): "why doesn't Gamepad in Windows get a new tag for primary and secondary settings
-- section?", "anywhere else missing it for this release?", then "go ahead w/ a revised RC".
-- Frames/SettingsPanel.lua Panel.NEW (2.5's): the Gamepad card on Windows (heads), Wrap Around at the Edges and Wrap
-- Around To inside it (keys), the Move & Size Your Bags button (buttons), beside Teozard's two (beta18).

local function boot(skin, padOn, extra)
	package.loaded.mock = nil
	local M = require("mock")
	local pad = padOn and dofile("tests/controller.lua")(M, { on = true }) or nil
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin or "modern" } }, whatsNewSeen = "2.4.1" }
	for k, v in pairs(extra or {}) do _G.BagSmithDB[k] = v end
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.5.0-beta32"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel, pad
end
local function settle(M) for _ = 1, 4 do M.runTimers() end end
local function tagOn(b) return (b and b.newTag and b.newTag:IsShown()) and true or false end
local function navOf(P, page) for _, b in ipairs(P.navButtons or {}) do if b.page == page then return b end end end
local function card(P, title) for _, m in ipairs(P.pools.more or {}) do if m:IsShown() and m.title == title then return m end end end
local function row(P, key)
	for _, pool in ipairs({ "pick", "check", "seg", "step", "dropdown" }) do
		for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end
	end
end
local function button(P, label)
	for _, b in ipairs(P.pools.btn or {}) do
		local t = (type(b.label) == "table" and b.label.text) or (b.GetText and b:GetText())
		if b:IsShown() and t == label then return b end
	end
end

------------------------------------------------------------------------
-- 1. 2.5's NEW list
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local N = P.NEW
	check(N.release == "2.5", "the list is 2.5's")
	check(N.heads["window/Gamepad"] == "window", "the Gamepad card, on Windows")
	check(N.keys.ctlWrap == "window" and N.keys.ctlWrapTo == "window", "Wrap Around at the Edges and Wrap Around To, on Windows")
	check(N.buttons["Move & Size Your Bags"] == "window", "the Move & Size Your Bags button, on Windows")
	check(N.keys.allCombined == "sections" and N.keys.__recentTab == "dynamic", "Teozard's two, as before")
	check(P:InRelease("heads", "window/Gamepad") and P:InRelease("keys", "ctlWrap") and P:InRelease("keys", "ctlWrapTo") and P:InRelease("buttons", "Move & Size Your Bags"),
		"all four this release's (searching \"new\" finds them)")
	check(P.MOVE_SIZE_BUTTON == "Move & Size Your Bags", "(the button's own words, so the tag finds it)")
end

------------------------------------------------------------------------
-- 2. In Settings, for someone updating, in both looks
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, true)
	P:Show(); settle(M)
	check(tagOn(navOf(P, "window")), skin .. ": Windows wears NEW in the page list")
	P:ShowPage("window"); settle(M)
	local g = card(P, "Gamepad")
	check(g ~= nil and tagOn(g), skin .. ": the Gamepad card's line wears NEW while it's folded")
	P:OpenMore("window/Gamepad", true); P:Refresh(); settle(M)
	check(tagOn(row(P, "ctlWrap")), skin .. ": Wrap Around at the Edges wears NEW")
	check(tagOn(row(P, "ctlWrapTo")), skin .. ": Wrap Around To wears NEW")
	local b = button(P, "Move & Size Your Bags")
	check(b ~= nil and tagOn(b), skin .. ": with the Controller UI on, Move & Size Your Bags wears NEW")
	-- seen: closed and opened again, the tags gone
	P:Hide(); settle(M); P:Show(); settle(M); P:ShowPage("window"); settle(M)
	check(not tagOn(navOf(P, "window")) and not tagOn(card(P, "Gamepad")), skin .. ": seen once, Windows and the card no longer wear it")
	check(P:InRelease("keys", "ctlWrap"), skin .. ": (still this release's for a search)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- Teozard's still show on their pages
	local n, M, P = boot("modern")
	P:Show(); settle(M)
	check(tagOn(navOf(P, "sections")) and tagOn(navOf(P, "dynamic")), "Sections and Dynamic Sections still wear NEW")
	-- a first install: nothing is new
	local n2, M2, P2 = boot("modern", false, { whatsNewSeen = nil })
	P2:MarkAllNewSeen()
	P2:Show(); settle(M2)
	check(not tagOn(navOf(P2, "window")) and not P2:NewPage("window"), "a first install: Windows wears no NEW")
end

------------------------------------------------------------------------
-- 3. Show Input Legend: a callout in the Gamepad card and Quick Setup's Gamepad Setup
------------------------------------------------------------------------
-- Shweep (13 Dec): "add in Quick Setup on the dedicated Gamepad page and same in settings a Callout that if you are using
-- Controller - we highly suggest having 'Show Input Legend' enabled to fully realize all input functions available to
-- you at any given time"
local function legendNote(P)
	for _, w in ipairs(P.pools.mininote or {}) do
		local t = w.title and ((w.title.GetText and w.title:GetText()) or w.title.text)
		if w:IsShown() and t == "Show Input Legend" then return w end
	end
end
local function noteText(w) return w and ((w.text.GetText and w.text:GetText()) or w.text.text) or "" end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, true)
	P:Show(); settle(M); P:ShowPage("window"); settle(M)
	P:OpenMore("window/Gamepad", true); P:Refresh(); settle(M)
	local w = legendNote(P)
	check(w ~= nil, skin .. ": the Gamepad card holds the Show Input Legend callout")
	check(noteText(w):find("we highly suggest turning on 'Show Input Legend' in the game's controller settings", 1, true) ~= nil, skin .. ": its words: turn on 'Show Input Legend'")
	check(not noteText(w):find("\226\128\148"), skin .. ": no dash")
	-- searching: the card found by "legend", the callout not drawn (as every callout)
	P:SetQuery("input legend"); settle(M)
	check(legendNote(P) == nil, skin .. ": while searching, no callout")
	check(row(P, "ctlWrap") ~= nil, skin .. ": and a search for \"input legend\" finds the Gamepad card (its rows)")
	P:SetQuery(""); settle(M)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	local n, M, P = boot("modern", true)
	local QS = n.QuickSetup
	QS:Open(false); settle(M)
	local at, combat
	for i, st in ipairs(QS.STEPS) do if st.key == "gamepad" then at = i end; if st.key == "combat" then combat = i end end
	check(at ~= nil, "(setup) Quick Setup's Gamepad Setup, with the Controller UI on")
	QS:Go(at); settle(M)
	check(legendNote(P) ~= nil, "Quick Setup's Gamepad Setup holds the callout too")
	if combat then QS:Go(combat); settle(M); check(legendNote(P) == nil, "and no other step does (Combat)") end
	check((n.errors or 0) == 0, "Quick Setup: no errors")
end

------------------------------------------------------------------------
-- The version
------------------------------------------------------------------------
do
	local toc = io.open("BagSmith/BagSmith.toc"):read("*a")
	check(toc:find("## Version: 2.5.0-beta32", 1, true) ~= nil, "the version: 2.5.0-beta32")
end
