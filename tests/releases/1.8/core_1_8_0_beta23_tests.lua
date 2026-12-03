-- (by design since 2.0.0-beta5) Settings is being redesigned in 2.0: on a redone page (Item Icons and Automations in
-- this beta) the settings beyond the essentials sit in folded More cards. This set is about those settings, not the
-- fold, so wherever it loads the addon it reads Settings with every More card open (SettingsPanel.moreOpen). The fold
-- itself is tested in tests/releases/2.0/core_2_0_0_beta5_itemicons_tests.lua and core_2_0_0_beta5_automations_tests.lua.
;(function()
	-- ======== 1.8.0-beta23 (Shweep: "we def should open it when guild bank opens") ========
	-- Forever doesn't open the bags with the guild bank. BagSmith follows its window, loaded on demand, as it follows a
	-- vendor: open with it, close with it, unless the bags were open already.
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = {} } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta5: every More card open; the note at the top of this file)
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	check(not n.Hooks.guildBankFollowed, "(setup) the guild bank's window isn't loaded yet")
	-- the game loads Blizzard_GuildBankUI when you first open the guild bank
	local gb = CreateFrame("Frame", "GuildBankFrame", UIParent)
	gb:Hide()
	M.fire("ADDON_LOADED", "Blizzard_GuildBankUI")
	check(n.Hooks.guildBankFollowed, "once it loads, BagSmith follows the guild bank's window")
	if n.Window:IsShown() then n.Window:Hide() end
	gb:Show(); M.runTimers()
	check(n.Window:IsShown(), "the guild bank opens: so do the bags")
	gb:Hide(); M.runTimers()
	check(not n.Window:IsShown(), "it closes: so do the bags")
	-- (by design since 1.11.0-beta3, Shweep's "1": Always Close closes the bags at every place, whether they opened for it or were open already). Bags you had open already stayed open here; Close If Auto-Opened is the choice that leaves them now.
	n.Window:Show()
	gb:Show(); M.runTimers(); gb:Hide(); M.runTimers()
	check(not n.Window:IsShown(), "bags you had open already close with it too (When I Leave: Always Close)")
	n:Set("closeOnLeave", "auto"); n.Window:Show()
	gb:Show(); M.runTimers(); gb:Hide(); M.runTimers()
	check(n.Window:IsShown(), "and stay open with Close If Auto-Opened")
	n:Set("closeOnLeave", "always")
	n.Window:Hide()
	n.Hooks.FollowGuildBank()
	gb:Show(); M.runTimers(); gb:Hide(); M.runTimers()
	check(not n.Window:IsShown(), "followed once only (no double hooks)")
	check((n.errors or 0) == 0, "no errors")
end)()

;(function()
	-- Auto Travel Mode: Leave Travel Mode at the Guild Bank (on by default), back on when it closes
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { travelMode = true } } }
	local n = M.loadAddon("BagSmith")
	if n.SettingsPanel then n.SettingsPanel.moreOpen = setmetatable({}, { __index = function() return true end }) end   -- (by design since 2.0.0-beta5: every More card open; the note at the top of this file)
	local gb = CreateFrame("Frame", "GuildBankFrame", UIParent); gb:Hide()
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	M.fire("ADDON_LOADED", "Blizzard_GuildBankUI")
	check(n.db.travelLeaveGuildBank == true, "on by default")
	gb:Show(); M.runTimers()
	check(n.ui.travelHold.guildbank == true and n:TravelHeld(), "at the guild bank: Travel Mode is off")
	check(n:TravelTip():find("at the guild bank", 1, true), "the signpost says why: " .. n:TravelTip())
	gb:Hide(); M.runTimers()
	check(not n.ui.travelHold.guildbank and not n:TravelHeld(), "closed: back on")
	n:Set("travelLeaveGuildBank", false)
	gb:Show(); M.runTimers()
	check(not n.ui.travelHold.guildbank, "turned off: Travel Mode stays on at the guild bank")
	gb:Hide(); M.runTimers()
	n:Set("travelLeaveGuildBank", true)
	gb:Show(); M.runTimers()
	n:Set("travelLeaveGuildBank", false)
	check(not n.ui.travelHold.guildbank, "turning it off while there lets go")
	gb:Hide(); M.runTimers()
	-- the setting is on the page
	n.SettingsPanel:Show(); n.SettingsPanel:ShowPage("automation")
	-- (by design since 2.0.0-beta5: on the redone Automations page the six Leave Travel Mode switches are six round
	-- toggles on one row, Step Aside At, in the Auto Travel Mode card. This one is the pill named Guild Bank; pointing at
	-- it says the name its row had. It was looked up among the page's switches by its key.)
	local row
	for _, w in ipairs(n.SettingsPanel.pools.toggles or {}) do if w:IsShown() then for _, b in ipairs(w.pills) do if b:IsShown() and b.key == "travelLeaveGuildBank" then row = b end end end end
	check(row and row.tip == "Leave Travel Mode at the Guild Bank" and row.label.text == "Guild Bank" and row.on == (n.db.travelLeaveGuildBank and true or false) and not row.disabled, "Settings > Automations lists it")
	check((n.errors or 0) == 0, "no errors")
end)()
