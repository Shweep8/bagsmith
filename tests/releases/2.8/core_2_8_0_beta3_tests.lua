-- ======== 2.8.0-beta3: a prompt offers the reload as soon as a language is picked ========
-- Shweep, asked whether picking a language should reload at once or remind like FlareUI (31 Dec): "I like a reload prompt
-- showing up". Frames/SettingsPanel.lua: Panel:AskLanguageReload, reloadInterface. Frames/Popups.lua: ns.Confirm's opts.
-- Core/Controller.lua: the question's strip says what its second button says.
local S = dofile("tests/navsweep.lua")
local settle = S.settle
local ASK = "Reload the interface now to change BagSmith's language?"

local function start(skin)
	local n, M, pad = S.boot({ skin = skin })
	n.Locale.testable = true   -- (a beta offers the Test Language; a release has nothing to pick until a language is started)
	local t = { n = n, M = M, pad = pad, P = n.SettingsPanel, reloads = 0 }
	_G.ReloadUI = function() t.reloads = t.reloads + 1 end
	t.P:Show(); t.P:ShowPage("general"); settle(M)
	function t.row() for _, w in ipairs(t.P.pools.dropdown) do if w:IsShown() and w.key == "language" then return w end end end
	-- as a player does it: the list opened from its button, the language clicked in it
	function t.pick(label)
		t.row().btn:GetScript("OnClick")(t.row().btn, "LeftButton")
		for _, r in ipairs(n.menuFrame.rows) do
			if r:IsShown() and r.text:GetText() == label then
				if t.byPad then pad.select(n.menuFrame, r); pad.click(r) else r:GetScript("OnClick")(r, "LeftButton") end
				return true
			end
		end
	end
	function t.asks() local q = n.Popups.confirm; return q and q:IsShown() and q.text:GetText() == ASK and q or nil end
	function t.said(text) for _, l in ipairs(M.log) do if tostring(l):find(text, 1, true) then return true end end return false end
	function t.note() for _, w in ipairs(t.P.pools.mininote) do if w:IsShown() and w.title:GetText() == "Reload to change the language" then return true end end return false end
	return t
end
local function click(b) b:GetScript("OnClick")(b, "LeftButton") end

for _, skin in ipairs({ "modern", "classic" }) do
	local T = skin .. ": "
	local t = start(skin)
	local n, M, P = t.n, t.M, t.P
	check(t.row() ~= nil and not t.asks(), T .. "(setup) Settings > General has the list, and asks nothing by itself")
	-- picked: the prompt, over Settings, with its own words
	check(t.pick("Test Language") and BagSmithDB.language == "test", T .. "a language picked is saved at once")
	local q = t.asks()
	check(q ~= nil, T .. "and the prompt shows right away")
	check(q and q.yes.label:GetText() == "Reload Now" and q.no.label:GetText() == "Later", T .. "its buttons say Reload Now and Later")
	check(q and not n.menuFrame:IsShown(), T .. "the list has closed")
	local point, over, rel = q:GetPoint(1)
	check(point == "CENTER" and over == P.frame and rel == "CENTER", T .. "it opens over the middle of Settings")
	check(q.yes:GetWidth() >= q.yes.label:GetStringWidth() + 16 and q.no:GetWidth() >= 70, T .. "each button has room for its words")
	check(t.reloads == 0, T .. "nothing reloads before an answer")
	-- Later: kept, and the note under the list still offers it
	click(q.no); settle(M)
	check(not t.asks() and t.reloads == 0 and BagSmithDB.language == "test", T .. "Later: the choice is kept, nothing reloads")
	check(t.note(), T .. "and the note under the list still offers the reload")
	-- the one in use again: nothing to ask
	t.pick("Game Language")
	check(not t.asks() and BagSmithDB.language == nil and not t.note(), T .. "back to the one in use: no prompt, and no note")
	-- picked again while the prompt is open, and back
	t.pick("Test Language"); check(t.asks() ~= nil, T .. "(asks again)")
	t.pick("Game Language"); check(not t.asks(), T .. "back to the one in use with the prompt open: it goes")
	-- picking what is picked already asks again, since it still waits for the reload
	t.pick("Test Language"); click(t.asks().no)
	t.pick("Test Language"); check(t.asks() ~= nil, T .. "the same one picked again after Later: it asks again")
	-- Reload Now
	click(t.asks().yes)
	check(t.reloads == 1 and not t.asks(), T .. "Reload Now: one reload, and the prompt goes")
	-- in the game a reload that works ends everything here; still running means it was refused
	check(not t.said("The interface didn't reload."), T .. "(nothing said in that moment)")
	settle(M)
	check(t.said("The interface didn't reload. Type /reload in chat to reload it."), T .. "still here a second later: chat says how to do it")
	-- any other question has its usual words, the gamepad's usual start and its usual place back
	n.Confirm(P.frame, "Sure?", function() end)
	q = n.Popups.confirm
	check(q.yes.label:GetText() == "Yes" and q.no.label:GetText() == "Cancel" and q.yes:GetWidth() == 70 and q.no:GetWidth() == 70, T .. "the next question says Yes and Cancel again")
	check(q.startYes == nil and q.noWord == nil and q.language == nil and q:GetPoint(1) == "TOP", T .. "and is an ordinary one")
	t.pick("Game Language"); check(q:IsShown(), T .. "picking a language closes no question but its own")
	q:Hide()
end

-- a fight: the choice is kept, no prompt, and chat says when
do
	local t = start("modern")
	t.M.combat = true
	t.pick("Test Language")
	check(BagSmithDB.language == "test" and not t.asks() and t.said("You can reload the interface once combat ends."), "in combat: kept, no prompt, and chat says to reload after the fight")
	t.M.combat = false
	t.pick("Test Language"); local q = t.asks()
	check(q ~= nil, "after the fight it asks")
	t.M.combat = true; t.M.log = {}; click(q.yes)
	check(t.reloads == 0 and t.said("You can reload the interface once combat ends."), "a fight started with the prompt open: Reload Now doesn't try, and says so")
	t.M.combat = false; t.P:Refresh(); settle(t.M)
	check(t.note(), "and the note under the list still offers it")
end

-- found by searching Settings, where the note isn't shown: the prompt is
do
	local t = start("modern")
	t.P:SetQuery("language"); settle(t.M)
	check(t.P:Searching() and t.row() ~= nil, "(setup) Settings' search finds the list")
	t.pick("Test Language"); settle(t.M)
	check(t.asks() ~= nil and not t.note(), "picked from Settings' search: it asks too")
end

-- with a gamepad
do
	local t = start("modern")
	local n, M, pad, P, C = t.n, t.M, t.pad, t.P, t.n.Controller
	t.byPad = true
	check(P.frame.ctlOpen == true, "(setup) Settings has the gamepad")
	t.pick("Test Language"); settle(M)
	local q = t.asks()
	check(q ~= nil and q.ctlOpen == true and pad.focused == q, "gamepad: the prompt takes it")
	check(pad.current == q.yes, "and it starts on Reload Now")
	local strip; for _, ft in ipairs(pad.footers) do if ft.name == C.STRIP_NAMES.ask then strip = ft end end
	check(table.concat(pad.prompts(strip), " | "):find("Later", 1, true) ~= nil, "the strip says Back is Later (" .. table.concat(pad.prompts(strip), " | ") .. ")")
	pad.back(q); settle(M)
	check(not t.asks() and t.reloads == 0 and pad.focused == P.frame, "B: later, back in Settings")
	t.pick("Test Language"); settle(M)
	pad.click(); check(t.reloads == 1, "A right after the pick: it reloads")
	n.Confirm(P.frame, "Sure?", function() end); settle(M)
	check(pad.current == n.Popups.confirm.no and table.concat(pad.prompts(strip), " | "):find("Cancel", 1, true) ~= nil, "any other question still starts on Cancel, and says so")
end
