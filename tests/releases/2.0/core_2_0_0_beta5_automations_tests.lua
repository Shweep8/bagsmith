-- ======== 2.0.0-beta5: the Automations page, and round toggles ========
-- The third Settings page redone to the pattern Shweep settled with the mockup on 26 Nov ("Toggles look great"):
--   One new piece, round toggles (Panel:Toggles): switches that belong together, as one row of pills instead of a line
--   each. A pill is a dot and a short name; pointing at it says the name its row had, and its help where it had one.
--   The page: a line saying what it is for; a plain card with Clean Up Bags When Opened (its help behind an (i)), Sell
--   Junk Automatically at Vendors, the six places BagSmith opens the bags at as pills under Open My Bags At, and When
--   I Leave; then three folded More cards, each saying in a line what it holds: Auto Travel Mode (its six places as
--   pills under Step Aside At), Prompts and Soul Shards.
-- Nothing saved changes: every setting keeps its key and what it saves, every help text is still there word for word,
-- a search still finds every row by the name it had, and a link to an old heading still lands.
-- The mock draws nothing: what is tested is what each piece is told (its shape's texture, size, place and color). How
-- a pill looks in the game is Shweep's to see.
-- (by design since 2.0.0-beta6, Shweep on beta5: "move soul shards back up again"; "third row on top card"; "I do
-- think the round toggles could look a tad crisper") Two things this set pinned have changed, and its checks say so
-- where they do. Soul Shards to Keep is the plain card's third row, its long help behind an (i), and its folded card
-- is gone: two More cards, not three. And a pill's round pieces are BagSmith's own discs, each piece hung from the
-- pill's top edge at a whole number of screen pixels. This set's sizes are in UI units, so it runs with one screen
-- pixel to a unit (boot); the beta6 set tests other scales.

-- (by design since 2.0.0-beta6: BagSmith's own discs, a larger for a pill's ends and a smaller for its dot; both were the game's round mask)
local ROUND, DOT, FLAT = "Interface\\AddOns\\BagSmith\\Media\\ui-disc.tga", "Interface\\AddOns\\BagSmith\\Media\\ui-disc-small.tga", "Interface\\Buttons\\WHITE8X8"
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	_G.PixelUtil = { GetPixelToUIUnitFactor = function() return 1 end }   -- (by design since 2.0.0-beta6: one screen pixel to a UI unit; the note at the top of this file)
	-- (by design since 2.0.0-beta6: a pill's bars have a height of their own now; the mock's textures forget a height set alone, so here they keep it)
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetHeight = function(self, h) self.h = h end; return t end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	if n.Locale then n.Locale.Choices = function() return {} end end   -- (by design since 2.8.0-beta1: with a language file there, General starts with the Language card; that card is checked in 2.8's own set, and this page here as it is without it)
	n.version = "2.0.0-beta5"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title .. " = " .. tostring(w.summary) end; return table.concat(t, " | ") end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
-- a row of round toggles by its name, its pills, and one pill by its setting
local function toggles(P, label) for _, w in ipairs(P.pools.toggles or {}) do if w:IsShown() and w.label == label then return w end end end
local function pills(r) local t = {}; for _, b in ipairs(r and r.pills or {}) do if b:IsShown() then t[#t + 1] = b end end; return t end
local function pill(P, key) for _, w in ipairs(shown(P, "toggles")) do for _, b in ipairs(pills(w)) do if b.key == key then return b end end end end
-- a row's pills as words: each name, a star when it is on, a tilde when it is disabled
local function said(r)
	local t = {}
	for _, b in ipairs(pills(r)) do t[#t + 1] = tostring(b.label.text) .. (b.on and "*" or "") .. (b.disabled and "~" or "") end
	return table.concat(t, "|")
end
local function keysShown(P)
	local t = {}
	for _, pool in ipairs({ "check", "seg", "pick", "step", "color", "dropdown" }) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	for _, w in ipairs(shown(P, "toggles")) do for _, b in ipairs(pills(w)) do t[b.key] = "pill" end end
	return t
end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function titles(P) local t = {}; for _, h in ipairs(shown(P, "ptitle")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function top(w) return -(w.points[1][5]) end
local function same(c, r, g, b) return c and math.abs(c[1] - r) < 1e-6 and math.abs(c[2] - g) < 1e-6 and math.abs(c[3] - b) < 1e-6 end
local function allOpen(P, M) P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers() end

local OPEN = { { "autoOpenVendor", "Vendors", "Auto-Open at Vendors" }, { "autoOpenMail", "Mailbox", "Auto-Open at the Mailbox" }, { "autoOpenTrade", "Trading", "Auto-Open When Trading" },
	{ "autoOpenAH", "Auction House", "Auto-Open at the Auction House" }, { "autoOpenBank", "Bank", "Auto-Open at the Bank" }, { "autoOpenGuildBank", "Guild Bank", "Auto-Open at the Guild Bank" } }
local TRAVEL = { { "travelLeaveBank", "Bank", "Leave Travel Mode at the Bank", "Turns it back on when you close the bank." },
	{ "travelLeaveGuildBank", "Guild Bank", "Leave Travel Mode at the Guild Bank", "Turns it back on when you close the guild bank." },
	{ "travelLeaveAH", "Auction House", "Leave Travel Mode at the Auction House", "Turns it back on when you close the auction house." },
	{ "travelLeaveVendor", "Vendors", "Leave Travel Mode at Vendors", "Turns it back on when you close the vendor." },
	{ "travelLeaveTaxi", "Flight Paths", "Leave Travel Mode During Flight Paths", "Turns it back on when you land." },
	{ "travelLeaveTrade", "Trading", "Leave Travel Mode When Trading", "Turns it back on when the trade is finished or canceled." } }
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the row shows this help with a
-- line break where each of the two spaces between its three sentences was; the words are the same)
local LEAVE_HELP = "Always Close closes your bags when you leave, even if you already had them open.\nClose If Auto-Opened leaves bags you already had open.\nNever Close leaves them all open."
local CLEAN_HELP = "Tidies your bags each time you open them, except in combat, at the bank or at a vendor."
local SELL_HELP = "Sells your grey and junk-marked items whenever you visit a vendor, grey favorites included. You can buy back the last 12."
-- (by design since 2.0.0-beta6: the same words in two places, who it is for under the row and the rest behind its (i))
local SHARD_HELP = "|cff8788eeWarlocks|r only."
local SHARD_INFO = "Soul Shards are only cleared when you click Clear Shards (on their section in your bags) or use the Loot Helper, and you always keep this many. Shards in your soul bag count toward it and are never cleared."

------------------------------------------------------------------------
-- 1. The page: its line, and the plain card
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("automation"); M.runTimers()
	local lines = texts(P)
	check(#lines == 1 and lines[1] == "Things BagSmith does for you automatically." and #shown(P, "head") == 0 and #shown(P, "pagetitle") == 1,
		skin .. ": Automations opens with a line saying what the page is for, under its title, and no headed card: " .. tostring(lines[1]))
	-- (by design since 2.0.0-beta18, Shweep: "Agreed": the plain card is two, Cleanup & Junk (Clean Up, Sell Junk, Soul
-- Shards to Keep) and Opening & Closing (Open My Bags At, When I Leave). It was one card, Bag Cleanup.)
	check(#shown(P, "card") == 2 and #shown(P, "caption") == 1 and shown(P, "caption")[1].label == "More", skin .. ": two plain cards, then a quiet More")
	-- Clean Up Bags When Opened: its help behind an (i)
	local c = row(P, "check", "cleanOnOpen")
	check(c and c.text.text == "Clean Up Bags When Opened" and c.info and c.info:IsShown() and c.info.title == "Clean Up Bags When Opened" and #c.info.lines == 1 and c.info.lines[1] == CLEAN_HELP
		and not c.help:IsShown(), skin .. ": Clean Up Bags When Opened's help is behind an (i), not a line under it")
	check(c.box:GetChecked() == false and c.box:IsEnabled(), skin .. ": it is off, as it starts")
	c.box:SetChecked(true); click(M, c.box)
	check(n.db.cleanOnOpen == true and row(P, "check", "cleanOnOpen").box:GetChecked() == true, skin .. ": ticking it turns it on")
	-- Sell Junk Automatically at Vendors: its help showing
	local j = row(P, "check", "autoSellJunk")
	check(j and j.text.text == "Sell Junk Automatically at Vendors" and j.help:IsShown() and j.help.text == SELL_HELP and not (j.info and j.info:IsShown()),
		skin .. ": Sell Junk Automatically at Vendors keeps its help line under it")
	j.box:SetChecked(true); click(M, j.box)
	check(n.db.autoSellJunk == true, skin .. ": ticking it turns it on")
	-- Open My Bags At: six pills
	local r = toggles(P, "Open My Bags At")
	check(r and r.text.text == "Open My Bags At" and #shown(P, "toggles") == 1, skin .. ": a row of round toggles named Open My Bags At")
	check(said(r) == "Vendors*|Mailbox*|Trading*|Auction House*|Bank*|Guild Bank*", skin .. ": six pills in order, all on as they start: " .. said(r))
	local ok = #pills(r) == 6
	for i, b in ipairs(pills(r)) do
		local want = OPEN[i]
		if not (want and b.key == want[1] and b.label.text == want[2] and b.tip == want[3] and b.tipHelp == nil and not b.disabled) then ok = false end
	end
	check(ok, skin .. ": each with its setting, its short name, and the name its row had as its tooltip")
	check(r.help:IsShown() and r.help.text == "BagSmith opens your bags when you visit these, and closes them when you leave.", skin .. ": the sentence about these places is the line under them")
	-- a pill follows its setting, and a click flips both
	n:Set("autoOpenMail", false); M.runTimers()
	check(said(toggles(P, "Open My Bags At")) == "Vendors*|Mailbox|Trading*|Auction House*|Bank*|Guild Bank*", skin .. ": a pill is off when its setting is: " .. said(toggles(P, "Open My Bags At")))
	click(M, pill(P, "autoOpenVendor"))
	check(n.db.autoOpenVendor == false and pill(P, "autoOpenVendor").on == false and n.db.autoOpenTrade == true, skin .. ": a click on Vendors turns Auto-Open at Vendors off, and only that")
	click(M, pill(P, "autoOpenVendor"))
	check(n.db.autoOpenVendor == true and pill(P, "autoOpenVendor").on == true, skin .. ": a second click turns it back on")
	click(M, pill(P, "autoOpenMail"))
	check(n.db.autoOpenMail == true and pill(P, "autoOpenMail").on == true, skin .. ": and a click on one that is off turns it on")
	for _, o in ipairs(OPEN) do click(M, pill(P, o[1])) end
	local allOff = true
	for _, o in ipairs(OPEN) do if n.db[o[1]] ~= false then allOff = false end end
	check(allOff and said(toggles(P, "Open My Bags At")) == "Vendors|Mailbox|Trading|Auction House|Bank|Guild Bank", skin .. ": each pill saves false under its own key")
	for _, o in ipairs(OPEN) do click(M, pill(P, o[1])) end
	local allOn = true
	for _, o in ipairs(OPEN) do if n.db[o[1]] ~= true then allOn = false end end
	check(allOn, skin .. ": and true again")
	-- When I Leave: the three written buttons, as it was
	local s = row(P, "seg", "closeOnLeave")
	local names = {}
	for _, b in ipairs(s and s.btns or {}) do if b:IsShown() then names[#names + 1] = b.label.text .. (b.active and "*" or "") end end
	check(s and s.text.text == "When I Leave" and table.concat(names, "|") == "Always Close*|Close If Auto-Opened|Never Close" and s.help:IsShown() and s.help.text == LEAVE_HELP,
		skin .. ": When I Leave is three written buttons with its help, as before: " .. table.concat(names, "|"))
	check(s.btns[1].points[1][1] == "TOPLEFT" and s.btns[1].points[1][4] == 0 and s.btns[2].points[1][4] == s.btns[1]:GetWidth() + 2 and -s.btns[1].points[1][5] > -s.help.points[1][3],
		skin .. ": its buttons on a line of their own under the help, left to right, as before")
	click(M, s.btns[2])
	check(n.db.closeOnLeave == "auto" and row(P, "seg", "closeOnLeave").btns[2].active, skin .. ": pressing Close If Auto-Opened sets it")
	-- in order down the card, all inside it
	-- (by design since 2.0.0-beta18: on two cards, the first three rows on the first and the other two on the second)
	local cards2 = shown(P, "card")
	table.sort(cards2, function(x, y) return top(x) < top(y) end)
	local cardF, cardG = cards2[1], cards2[2]
	local a, b2, c2, d = top(row(P, "check", "cleanOnOpen")), top(row(P, "check", "autoSellJunk")), top(toggles(P, "Open My Bags At")), top(row(P, "seg", "closeOnLeave"))
	-- (by design since 2.0.0-beta6: Soul Shards to Keep is the card's third row, so five rows and four hairlines; it was four and three)
	local sk = row(P, "step", "shardKeep")
	check(sk and sk.text.text == "Soul Shards to Keep" and sk.help:IsShown() and sk.help.text == SHARD_HELP and sk.info and sk.info:IsShown() and sk.info.title == "Soul Shards to Keep" and #sk.info.lines == 1 and sk.info.lines[1] == SHARD_INFO,
		skin .. ": Soul Shards to Keep says who it is for under it, and the rest is behind an (i)")
	check(top(cardF) < a and a < b2 and b2 < top(sk) and top(sk) + sk:GetHeight() <= top(cardF) + cardF:GetHeight() and top(cardF) + cardF:GetHeight() <= top(cardG)
		and top(cardG) < c2 and c2 < d and d + row(P, "seg", "closeOnLeave"):GetHeight() <= top(cardG) + cardG:GetHeight() and top(cardG) + cardG:GetHeight() < top(shown(P, "caption")[1]) + 22,
		skin .. ": Clean Up, Sell Junk, Soul Shards to Keep, Open My Bags At, When I Leave, in that order on the card")
	-- (by design since 2.0.0-beta18: on two cards, a hairline between rows of one card: two and one; it was four on one card)
	check(#shown(P, "sep") == 3, skin .. ": a hairline between one row and the next on each card")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Greyed while Blizzard's bags are on the bag key
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin, { replaceBlizzardBags = false, autoOpenMail = false, autoOpenAH = false })
	P:ShowPage("automation"); M.runTimers()
	local r = toggles(P, "Open My Bags At")
	check(said(r) == "Vendors*~|Mailbox~|Trading*~|Auction House~|Bank*|Guild Bank*~", skin .. ": with Blizzard's bags on the bag key, every pill but the Bank's is disabled, each showing its saved value: " .. said(r))
	-- a disabled pill does nothing
	for _, o in ipairs(OPEN) do if o[1] ~= "autoOpenBank" then click(M, pill(P, o[1])) end end
	check(n.db.autoOpenVendor == true and n.db.autoOpenMail == false and n.db.autoOpenTrade == true and n.db.autoOpenAH == false and n.db.autoOpenGuildBank == true
		and said(toggles(P, "Open My Bags At")) == "Vendors*~|Mailbox~|Trading*~|Auction House~|Bank*|Guild Bank*~", skin .. ": a click on a disabled pill changes nothing")
	-- the Bank's is live: the bank opens BagSmith's bags either way
	click(M, pill(P, "autoOpenBank"))
	check(n.db.autoOpenBank == false and said(toggles(P, "Open My Bags At")) == "Vendors*~|Mailbox~|Trading*~|Auction House~|Bank|Guild Bank*~", skin .. ": the Bank's pill still works")
	click(M, pill(P, "autoOpenBank"))
	-- a disabled pill is faint: each color most of the way back to the card's
	local onE, onF, onI = P.PillColors(true, false, false)
	local dE, dF, dI = P.PillColors(true, true, false)
	local offE = P.PillColors(false, false, false)
	local dOffE = P.PillColors(false, true, false)
	local v, bank, mail = pill(P, "autoOpenVendor"), pill(P, "autoOpenBank"), pill(P, "autoOpenMail")
	check(same(v.edge[1].color, dE[1], dE[2], dE[3]) and same(bank.edge[1].color, onE[1], onE[2], onE[3]) and not same(v.edge[1].color, onE[1], onE[2], onE[3]),
		skin .. ": a disabled pill that is on is drawn faint, the Bank's at full strength")
	check(same(mail.edge[1].color, dOffE[1], dOffE[2], dOffE[3]) and not same(mail.edge[1].color, offE[1], offE[2], offE[3]) and not same(mail.edge[1].color, dE[1], dE[2], dE[3]),
		skin .. ": a disabled pill that is off is fainter than an off one, and not the same as a disabled one that is on")
	local _, cardFill = P.PillColors(false, false, false)   -- (an off pill's fill is the card's own color)
	local function dist(a, b) return math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) + math.abs(a[3] - b[3]) end
	check(dist(dE, cardFill) < dist(onE, cardFill) * 0.5 and dist(dI, cardFill) < dist(onI, cardFill) * 0.75 and dist(dF, cardFill) < dist(onF, cardFill),
		skin .. ": faint means nearer the card's color: the edge, the fill and the name")
	check(same(v.label.textColor, dI[1], dI[2], dI[3]) and same(bank.label.textColor, onI[1], onI[2], onI[3]), skin .. ": its name is faint too")
	-- pointing at a disabled pill does not light it
	local before = { v.fill[1].color[1], v.fill[1].color[2], v.fill[1].color[3] }
	M.enter(v)
	check(same(v.fill[1].color, before[1], before[2], before[3]), skin .. ": the pointer does not light a disabled pill")
	v:GetScript("OnLeave")(v)
	-- back on the bag key: all six live again
	n:Set("replaceBlizzardBags", true); M.runTimers()
	check(said(toggles(P, "Open My Bags At")) == "Vendors*|Mailbox|Trading*|Auction House|Bank*|Guild Bank*", skin .. ": with BagSmith on the bag key again, all six work: " .. said(toggles(P, "Open My Bags At")))
	click(M, pill(P, "autoOpenMail"))
	check(n.db.autoOpenMail == true, skin .. ": and a click turns one on")
	-- When I Leave is never greyed
	local s = row(P, "seg", "closeOnLeave")
	check(s and s.btns[1]:IsEnabled() and s.btns[1].active, skin .. ": When I Leave is as it was")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. A pill: its shape, its colors, where it sits
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("automation"); M.runTimers()
	n:Set("autoOpenMail", false); M.runTimers()
	local r = toggles(P, "Open My Bags At")
	check(P.PILL_H == 30 and P.PILL_GAP == 8 and P.PILL_DOT == 12 and P.PILL_PAD == 12 and P.PILL_EDGE == 1 and P.PILL_RING == 2, skin .. ": a pill is 30 tall, 8 from the next, its dot 12 across, its edge one pixel, a hollow dot's ring two")
	-- every pill the same height, as wide as its name needs: 12, the dot, 8, the name, 12
	local ok = true
	for _, b in ipairs(pills(r)) do
		if b:GetHeight() ~= 30 or b:GetWidth() ~= 12 + 12 + 8 + #b.label.text * 6 + 12 then ok = false end
		if b:GetParent() ~= r or b.points[1][1] ~= "TOPLEFT" or b.points[1][2] ~= r or b.points[1][3] ~= "TOPLEFT" or #b.points ~= 1 then ok = false end
	end
	check(ok, skin .. ": every pill 30 tall and as wide as its dot and name need, placed from the row's top left")
	-- side by side 8 apart, under the row's name; the next line when the row is full, 8 below
	local rowW = r:GetWidth()
	local x, line, flow = 0, 0, true
	for _, b in ipairs(pills(r)) do
		if x > 0 and x + b:GetWidth() > rowW then x, line = 0, line + 1 end
		if b.points[1][4] ~= x or b.points[1][5] ~= -(26 + line * 38) then flow = false end
		x = x + b:GetWidth() + 8
	end
	check(flow and rowW == 493 and line == 1 and pill(P, "autoOpenGuildBank").points[1][4] == 0 and pill(P, "autoOpenGuildBank").points[1][5] == -64 and pill(P, "autoOpenBank").points[1][4] == 412,
		skin .. ": the pills run left to right 8 apart, 26 under the row's top, and the one that does not fit starts the next line, 8 below (" .. rowW .. " wide here)")
	check(r:GetHeight() == 26 + 30 + 8 + 30 + 6 + 14 + 10 and r.help.points[1][1] == "TOPLEFT" and r.help.points[1][3] == -(26 + 68 + 6), skin .. ": the help line sits under the last line of pills, and the row is as tall as all of it: " .. r:GetHeight())
	-- the shape: an edge of two discs and a bar, the same a pixel smaller over it for the fill, a round dot
	local shape = true
	for _, b in ipairs(pills(r)) do
		local e, f = b.edge, b.fill
		if not (#e == 3 and e[1].texture == ROUND and e[2].texture == ROUND and e[3].texture == FLAT and e[1].w == 30 and e[1].h == 30 and e[2].w == 30 and e[2].h == 30) then shape = false end
		-- (by design since 2.0.0-beta6: every piece hangs from the pill's top edge with a height of its own; the discs
		-- were hung from its middle, and the bars stretched from its top to its bottom)
		if not (e[1].points[1][1] == "TOPLEFT" and e[1].points[1][4] == 0 and e[1].points[1][5] == 0 and e[2].points[1][1] == "TOPRIGHT" and e[2].points[1][4] == 0 and e[2].points[1][5] == 0) then shape = false end
		if not (e[3].points[1][1] == "TOPLEFT" and e[3].points[1][4] == 15 and e[3].points[1][5] == 0 and e[3].points[2][1] == "TOPRIGHT" and e[3].points[2][4] == -15 and e[3].points[2][5] == 0 and e[3].h == 30) then shape = false end
		if not (#f == 3 and f[1].texture == ROUND and f[2].texture == ROUND and f[3].texture == FLAT and f[1].w == 28 and f[1].h == 28 and f[2].w == 28 and f[2].h == 28) then shape = false end
		if not (f[1].points[1][1] == "TOPLEFT" and f[1].points[1][4] == 1 and f[1].points[1][5] == -1 and f[2].points[1][1] == "TOPRIGHT" and f[2].points[1][4] == -1 and f[2].points[1][5] == -1) then shape = false end
		if not (f[3].points[1][1] == "TOPLEFT" and f[3].points[1][4] == 15 and f[3].points[1][5] == -1 and f[3].points[2][1] == "TOPRIGHT" and f[3].points[2][4] == -15 and f[3].points[2][5] == -1 and f[3].h == 28) then shape = false end
		for i = 1, 3 do if e[i].layer ~= "BACKGROUND" or f[i].layer ~= "BORDER" then shape = false end end
		if not (b.dot.texture == DOT and b.dot.w == 12 and b.dot.h == 12 and b.dot.points[1][1] == "LEFT" and b.dot.points[1][4] == 12 and b.dot.layer == "ARTWORK") then shape = false end
		if not (b.dotHole.texture == DOT and b.dotHole.w == 8 and b.dotHole.h == 8 and b.dotHole.points[1][1] == "CENTER" and b.dotHole.points[1][2] == b.dot and b.dotHole.sublayer == 1 and (b.dot.sublayer or 0) == 0) then shape = false end
		if not (b.label.points[1][1] == "LEFT" and b.label.points[1][2] == b.dot and b.label.points[1][3] == "RIGHT" and b.label.points[1][4] == 8) then shape = false end
	end
	check(shape, skin .. ": each pill is two discs and a bar for its edge, the same a pixel smaller over them for its fill, a round dot, then its name")
	-- the colors: from the look and the accent, every one solid
	local ar, ag, ab = n.Skins:Accent()
	local on, off = pill(P, "autoOpenVendor"), pill(P, "autoOpenMail")
	local solid = true
	for _, b in ipairs(pills(r)) do
		for i = 1, 3 do if b.edge[i].color[4] ~= 1 or b.fill[i].color[4] ~= 1 then solid = false end end
		if b.dot.color[4] ~= 1 or b.dotHole.color[4] ~= 1 then solid = false end
		for i = 2, 3 do if not same(b.edge[i].color, b.edge[1].color[1], b.edge[1].color[2], b.edge[1].color[3]) or not same(b.fill[i].color, b.fill[1].color[1], b.fill[1].color[2], b.fill[1].color[3]) then solid = false end end
	end
	check(solid, skin .. ": every piece is a solid color, and a pill's three edge pieces are one color, as its three fill pieces are")
	check(same(on.edge[1].color, ar, ag, ab) and same(on.dot.color, ar, ag, ab) and not on.dotHole:IsShown(), skin .. ": on: the edge is the accent, and the dot is filled with it")
	local mr, mg, mb = n.Skins:Color("muted")
	check(not same(off.edge[1].color, ar, ag, ab) and same(off.dot.color, off.edge[1].color[1], off.edge[1].color[2], off.edge[1].color[3]) and off.dotHole:IsShown()
		and same(off.dotHole.color, off.fill[1].color[1], off.fill[1].color[2], off.fill[1].color[3]), skin .. ": off: a quiet edge, and the dot a hollow ring of it (its middle is the pill's fill)")
	local bg = n.Skins:Current().bg
	local cardC = skin == "classic" and { bg[1] * 0.82, bg[2] * 0.82, bg[3] * 0.82 } or { bg[1] + (1 - bg[1]) * 0.025, bg[2] + (1 - bg[2]) * 0.025, bg[3] + (1 - bg[3]) * 0.025 }
	check(same(off.fill[1].color, cardC[1], cardC[2], cardC[3]), skin .. ": off: the fill is the card's own color (the look's background under the card's wash)")
	check(on.fill[1].color[1] > off.fill[1].color[1] and on.fill[1].color[2] > off.fill[1].color[2] and on.fill[1].color[3] > off.fill[1].color[3] and on.fill[1].color[1] - off.fill[1].color[1] < 0.12,
		skin .. ": on: the fill is a touch lighter than the card")
	check(off.edge[1].color[1] > cardC[1] and off.edge[1].color[1] < mr + 1e-6 and same(off.edge[1].color, cardC[1] + (mr - cardC[1]) * 0.65, cardC[2] + (mg - cardC[2]) * 0.65, cardC[3] + (mb - cardC[3]) * 0.65),
		skin .. ": off: the edge is between the card's color and the quiet text's")
	local hr, hg, hb = n.Skins:Color("heading")
	check(same(on.label.textColor, hr, hg, hb) and same(off.label.textColor, mr, mg, mb), skin .. ": the name is bright when on and quiet when off")
	local tr, tg, tb = n.Skins:Color("text")
	check(same(r.text.textColor, tr, tg, tb) and same(r.help.textColor, mr, mg, mb) and r.text.points[1][1] == "TOPLEFT" and r.text.points[1][2] == 2 and r.text.points[1][3] == -6,
		skin .. ": the row's own name is in the text color at its top left, as every row's is, and its help line is quiet")
	-- the accent changes: the pills that are on follow
	n:Set("accent", "33cc66"); M.runTimers()
	local nr, ng, nb = n.Skins:Accent()
	check(same(pill(P, "autoOpenVendor").edge[1].color, nr, ng, nb) and same(pill(P, "autoOpenVendor").dot.color, nr, ng, nb) and not same(pill(P, "autoOpenMail").edge[1].color, nr, ng, nb) and math.abs(nr - 0.2) < 1e-6,
		skin .. ": a new accent color: the pills that are on take it")
	n:Set("accent", "fac775"); M.runTimers()
	-- the pointer: Modern lightens the pill under it; the Classic look leaves it alone, as it does every other button
	on = pill(P, "autoOpenVendor")
	local f0 = { on.fill[1].color[1], on.fill[1].color[2], on.fill[1].color[3] }
	M.enter(on)
	if skin == "modern" then
		check(on.hover and on.fill[1].color[1] > f0[1] and on.fill[3].color[1] > f0[1] and same(on.edge[1].color, ar, ag, ab), skin .. ": the pointer on a pill lightens its fill")
	else
		check(same(on.fill[1].color, f0[1], f0[2], f0[3]), skin .. ": the pointer on a pill leaves it as it is in the Classic look")
	end
	on:GetScript("OnLeave")(on)
	check(not on.hover and same(on.fill[1].color, f0[1], f0[2], f0[3]), skin .. ": and it is as it was when the pointer leaves")
	check(not on.SetClassic and on:GetObjectType() == "Button", skin .. ": a pill is a plain button: the Classic look does not dress it in the game's red art")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- the widget by itself: wrapping in a narrow row, a long name, a reused row, a row with no help
	local n, M, P = boot("modern")
	P:ShowPage("automation"); M.runTimers()
	check(#pills(toggles(P, "Open My Bags At")) == 6, "(the page's row has six pills)")
	P:ShowPage("look"); M.runTimers()
	check(#shown(P, "toggles") == 0, "(Style has no round toggles: the row is put away)")
	local function narrow(times, fn) if times == 0 then return fn() end P:Indented(function() narrow(times - 1, fn) end) end
	-- a reused row: two items where it had six
	P:Toggles("Two Places", { { key = "autoOpenVendor", label = "Vendors", tip = "One" }, { key = "autoOpenMail", label = "Mailbox", tip = "Two", tipHelp = "More about two." } })
	local r = toggles(P, "Two Places")
	local hidden = 0
	for _, b in ipairs(r.pills) do if not b:IsShown() then hidden = hidden + 1 end end
	check(r and r == P.pools.toggles[1] and #r.pills == 6 and #pills(r) == 2 and hidden == 4 and said(r) == "Vendors*|Mailbox*", "a reused row shows the pills it is given and hides the ones it no longer needs: " .. said(r))
	check(pills(r)[2].tip == "Two" and pills(r)[2].tipHelp == "More about two." and pills(r)[1].tipHelp == nil, "and a reused pill takes its new tooltip, and loses the old one's second line")
	check(not r.help:IsShown() and r.help.text == "" and r:GetHeight() == 26 + 30 + 10 and r:GetWidth() == 513, "a row with no help is its name, its pills and nothing under them: " .. r:GetHeight())
	-- narrow: 513 less 20 indents of 18 is 153; two pills of 86 do not fit side by side
	narrow(20, function()
		P:Toggles("Narrow", { { key = "autoOpenVendor", label = "Vendors" }, { key = "autoOpenMail", label = "Mailbox" }, { key = "autoOpenAH", label = "AH" }, { key = "autoOpenBank", label = "Bank" } }, "Help under them.")
	end)
	local w = toggles(P, "Narrow")
	local p = pills(w)
	check(w:GetWidth() == 153 and p[1].points[1][4] == 0 and p[1].points[1][5] == -26 and p[2].points[1][4] == 0 and p[2].points[1][5] == -64
		and p[3].points[1][4] == 94 and p[3].points[1][5] == -64 and p[4].points[1][4] == 0 and p[4].points[1][5] == -102,
		"a narrow row: one pill, then two that fit side by side, then one more, each line 38 under the last")
	check(w:GetHeight() == 26 + 3 * 30 + 2 * 8 + 6 + 14 + 10 and w.help.points[1][3] == -(26 + 106 + 6), "and the row grows by a line of pills each time: " .. w:GetHeight())
	-- a name too long for the row stays on its own line, never pushed below an empty one
	narrow(20, function()
		P:Toggles("Long", { { key = "autoOpenVendor", label = "A Place With a Very Long Name Indeed" }, { key = "autoOpenMail", label = "Mailbox" } })
	end)
	local l = pills(toggles(P, "Long"))
	check(l[1]:GetWidth() > 153 and l[1].points[1][4] == 0 and l[1].points[1][5] == -26 and l[2].points[1][4] == 0 and l[2].points[1][5] == -64, "a pill longer than the row sits alone on its line, and the next starts the line below")
	-- a row exactly full does not wrap, and a pixel more does. (The mock's letters are 6 px each and the row is an odd
	-- 513 wide, so the last name's width is given by hand: 93 px ends the fifth pill at 513 exactly.)
	P:ShowPage("look"); M.runTimers()
	local five = { { key = "autoOpenVendor", label = "Vendors" }, { key = "autoOpenMail", label = "Mailbox" }, { key = "autoOpenTrade", label = "Trading" }, { key = "autoOpenBank", label = "Banking" }, { key = "autoOpenAH", label = "Last" } }
	local lastLabel = P.pools.toggles[1].pills[5].label
	local realWidth = lastLabel.GetStringWidth
	lastLabel.GetStringWidth = function() return 93 end
	P:Toggles("Full", five)
	local o = pills(toggles(P, "Full"))
	check(toggles(P, "Full") == P.pools.toggles[1] and o[5]:GetWidth() == 137 and o[5].points[1][4] == 376 and o[5].points[1][5] == -26, "a row exactly full keeps its last pill on the line: it ends at " .. (o[5].points[1][4] + o[5]:GetWidth()))
	check(o[2].tip == nil and o[2].tipHelp == nil and o[2].label.text == "Mailbox", "(and a reused pill given no tooltip has none: not the one it had as Two Places' second)")
	P:ShowPage("look"); M.runTimers()
	lastLabel.GetStringWidth = function() return 93.2 end
	P:Toggles("Over", five)
	o = pills(toggles(P, "Over"))
	check(o[5]:GetWidth() == 138 and o[5].points[1][4] == 0 and o[5].points[1][5] == -64 and toggles(P, "Over"):GetHeight() == 26 + 68 + 10, "a fraction of a pixel more (a width is rounded up to whole pixels) and it goes to the next line")
	lastLabel.GetStringWidth = realWidth
	-- an empty list: a name and nothing else
	P:ShowPage("look"); M.runTimers()
	P:Toggles("Empty", {})
	check(#pills(toggles(P, "Empty")) == 0 and toggles(P, "Empty"):GetHeight() == 26 + 10, "a row given no items has no pills")
	-- a disabled pill shows what it is told, not the setting
	P:ShowPage("look"); M.runTimers()
	P:Toggles("Told", { { key = "autoOpenVendor", label = "Vendors", disabled = true, checked = false }, { key = "autoOpenMail", label = "Mailbox", disabled = true, checked = true }, { key = "autoOpenBank", label = "Bank", checked = false } })
	check(n.db.autoOpenVendor == true and said(toggles(P, "Told")) == "Vendors~|Mailbox*~|Bank*", "a disabled pill shows the value it is given; one that is not disabled shows its setting: " .. said(toggles(P, "Told")))
	P:ShowPage("automation"); M.runTimers()
	local back = toggles(P, "Open My Bags At")
	check(said(back) == "Vendors*|Mailbox*|Trading*|Auction House*|Bank*|Guild Bank*" and #shown(P, "toggles") == 1 and back == P.pools.toggles[1] and back.help:IsShown() and back.help.text ~= ""
		and pills(back)[1].tip == "Auto-Open at Vendors" and not pills(back)[1].disabled, "back on Automations the row is the page's own again: six pills showing, its help line too")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 4. Pointing at a pill: its full name, and its help
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local title
	GameTooltip.SetText = function(_, text) title = text end
	P:ShowPage("automation"); M.runTimers()
	local ok = true
	for _, o in ipairs(OPEN) do
		local b = pill(P, o[1])
		title = nil; GameTooltip.lines = nil; GameTooltip:Hide()
		if not (M.enter(b) and title == o[3] and GameTooltip.shown and GameTooltip.owner == b and #GameTooltip.lines == 0) then ok = false end
		b:GetScript("OnLeave")(b)
		if GameTooltip.shown then ok = false end
	end
	check(ok, skin .. ": pointing at an Open My Bags At pill says the name its row had, and it goes when the pointer leaves")
	click(M, more(P, "Auto Travel Mode"))
	ok = true
	for _, t in ipairs(TRAVEL) do
		local b = pill(P, t[1])
		title = nil; GameTooltip.lines = nil; GameTooltip:Hide()
		if not (M.enter(b) and title == t[3] and GameTooltip.shown and GameTooltip.owner == b and #GameTooltip.lines == 1 and GameTooltip.lines[1] == t[4]) then ok = false end
		b:GetScript("OnLeave")(b)
	end
	check(ok, skin .. ": pointing at a Step Aside At pill says the name its row had and, under it, its help")
	-- Settings' own help, like an (i): it shows with Show Help Tooltips off
	n:Set("helpTips", false); M.runTimers()
	title = nil; GameTooltip:Hide()
	local b = pill(P, "travelLeaveTaxi")
	check(M.enter(b) and title == "Leave Travel Mode During Flight Paths" and GameTooltip.lines[1] == "Turns it back on when you land." and GameTooltip.shown, skin .. ": it shows with Show Help Tooltips off too, as an (i) does")
	b:GetScript("OnLeave")(b)
	-- but not over bags faded for combat, when BagSmith shows no tooltips
	n:Set("combatFade", true); M.runTimers()
	M.combat = true
	title = nil; GameTooltip:Hide()
	M.enter(b)
	check(title == nil and not GameTooltip.shown, skin .. ": and not while BagSmith's tooltips are off for combat")
	M.combat = false
	-- a disabled pill still says its name
	n:Set("replaceBlizzardBags", false); M.runTimers()
	title = nil
	local v = pill(P, "autoOpenVendor")
	check(v.disabled and M.enter(v) and title == "Auto-Open at Vendors" and GameTooltip.shown, skin .. ": a disabled pill still says its name")
	v:GetScript("OnLeave")(v)
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 5. The More cards (by design since 2.0.0-beta6: two; Soul Shards, the third, is a row on the plain card)
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("automation"); M.runTimers()
	check(mores(P) == "Auto Travel Mode = Full bags at all six places | Prompts = BagSmith answers none for you" and more(P, "Soul Shards") == nil,
		skin .. ": two More cards, in order, and what each holds: " .. mores(P))
	local k = keysShown(P)
	check(not more(P, "Auto Travel Mode").open and not more(P, "Prompts").open and not k.travelLeaveBank and not k.autoConfirm and not k.autoConfirmKey
		and k.cleanOnOpen == "check" and k.autoSellJunk == "check" and k.shardKeep == "step" and k.autoOpenVendor == "pill" and k.closeOnLeave == "seg", skin .. ": closed, their settings are not on the page; the card's are, Soul Shards to Keep among them")
	check(top(more(P, "Auto Travel Mode")) < top(more(P, "Prompts")) and top(shown(P, "caption")[1]) < top(more(P, "Auto Travel Mode")), skin .. ": under the quiet More, one below the other")
	-- Auto Travel Mode's line: all six, some, none
	n:Set("travelLeaveTaxi", false); M.runTimers()
	check(more(P, "Auto Travel Mode").summary == "Full bags at 5 of six places", skin .. ": one place off: " .. tostring(more(P, "Auto Travel Mode").summary))
	local lines = {}
	for i, key in ipairs({ "travelLeaveBank", "travelLeaveGuildBank", "travelLeaveAH", "travelLeaveVendor", "travelLeaveTrade" }) do
		n:Set(key, false); M.runTimers()
		lines[i] = more(P, "Auto Travel Mode").summary
	end
	check(table.concat(lines, " / ") == "Full bags at 4 of six places / Full bags at 3 of six places / Full bags at 2 of six places / Full bags at 1 of six places / Travel Mode stays on everywhere",
		skin .. ": and as each of the others goes off: " .. table.concat(lines, " / "))
	n:Set("travelLeaveGuildBank", true); M.runTimers()
	check(more(P, "Auto Travel Mode").summary == "Full bags at 1 of six places", skin .. ": one place back on")
	for _, t in ipairs(TRAVEL) do n:Set(t[1], true) end
	M.runTimers()
	check(more(P, "Auto Travel Mode").summary == "Full bags at all six places", skin .. ": all six on again")
	-- Prompts' line
	n:Set("autoConfirm", true); M.runTimers()
	check(more(P, "Prompts").summary == "BagSmith answers some for you", skin .. ": Auto-Confirm on: " .. tostring(more(P, "Prompts").summary))
	n:Set("autoConfirm", false); M.runTimers()
	check(more(P, "Prompts").summary == "BagSmith answers none for you", skin .. ": and off again")
	-- Soul Shards to Keep (by design since 2.0.0-beta6: the row itself shows the number; a folded card's line did)
	n:Set("shardKeep", 3); M.runTimers()
	check(row(P, "step", "shardKeep").value.text == "3", skin .. ": three shards to keep: " .. tostring(row(P, "step", "shardKeep").value.text))
	n:Set("shardKeep", 12); M.runTimers()
	check(row(P, "step", "shardKeep").value.text == "12", skin .. ": and twelve")

	-- Auto Travel Mode, open
	click(M, more(P, "Auto Travel Mode"))
	local tl = texts(P)
	-- (by design since 2.0.0-beta31, Shweep: "can we also include the sign post under automations for travel mode header?":
	-- the signpost in the line where it names it, and before the card's name)
	check(more(P, "Auto Travel Mode").open and #tl == 2 and tl[2] == "Travel Mode is a compact view for adventuring. The signpost " .. P.IconText(P.SIGNPOST, 14) .. " by the close button turns it on and off. It steps aside at these places, and comes back when you leave."
		and more(P, "Auto Travel Mode").text.text == P.IconText(P.SIGNPOST, 16) .. " Auto Travel Mode",
		skin .. ": Auto Travel Mode opens with its two sentences about Travel Mode and one about these places: " .. tostring(tl[2]))
	local r = toggles(P, "Step Aside At")
	check(r and r.text.text == "Step Aside At" and said(r) == "Bank*|Guild Bank*|Auction House*|Vendors*|Flight Paths*|Trading*" and not r.help:IsShown() and #shown(P, "toggles") == 2,
		skin .. ": then six pills under Step Aside At, in the order its rows had: " .. said(r))
	local ok = #pills(r) == 6
	for i, b in ipairs(pills(r)) do
		local want = TRAVEL[i]
		if not (want and b.key == want[1] and b.label.text == want[2] and b.tip == want[3] and b.tipHelp == want[4] and not b.disabled) then ok = false end
	end
	check(ok, skin .. ": each with its setting, its short name, and the name and help its row had, word for word")
	check(top(more(P, "Auto Travel Mode")) < top(r) and top(r) + r:GetHeight() < top(more(P, "Prompts")) and #shown(P, "card") == 3, skin .. ": on a card hanging from Auto Travel Mode's line, above Prompts")   -- (by design since 2.0.0-beta18: the two plain cards and this one)
	click(M, pill(P, "travelLeaveAH"))
	check(n.db.travelLeaveAH == false and pill(P, "travelLeaveAH").on == false and more(P, "Auto Travel Mode").summary == "Full bags at 5 of six places" and more(P, "Auto Travel Mode").open,
		skin .. ": a click on Auction House turns Leave Travel Mode at the Auction House off, the card's line follows, and it stays open")
	click(M, pill(P, "travelLeaveAH"))
	check(n.db.travelLeaveAH == true and pill(P, "travelLeaveAH").on == true, skin .. ": and a second click turns it back on")
	for _, t in ipairs(TRAVEL) do click(M, pill(P, t[1])) end
	local allOff = true
	for _, t in ipairs(TRAVEL) do if n.db[t[1]] ~= false then allOff = false end end
	check(allOff and said(toggles(P, "Step Aside At")) == "Bank|Guild Bank|Auction House|Vendors|Flight Paths|Trading" and more(P, "Auto Travel Mode").summary == "Travel Mode stays on everywhere", skin .. ": each pill saves false under its own key")
	for _, t in ipairs(TRAVEL) do click(M, pill(P, t[1])) end
	-- these are never greyed: Blizzard's bags on the bag key is about opening, not Travel Mode
	n:Set("replaceBlizzardBags", false); M.runTimers()
	check(said(toggles(P, "Step Aside At")) == "Bank*|Guild Bank*|Auction House*|Vendors*|Flight Paths*|Trading*", skin .. ": Step Aside At is not greyed with Blizzard's bags on the bag key, as its rows were not")
	n:Set("replaceBlizzardBags", true); M.runTimers()

	-- Prompts, open: and Auto Travel Mode folds
	click(M, more(P, "Prompts"))
	k = keysShown(P)
	check(more(P, "Prompts").open and not more(P, "Auto Travel Mode").open and not k.travelLeaveBank and not toggles(P, "Step Aside At"), skin .. ": opening Prompts folds Auto Travel Mode: one open at a time")
	tl = texts(P)
	check(#tl == 2 and tl[2] == "Some actions ask yes or no first, like equipping gear that binds or replacing an enchant. BagSmith can answer Yes for you on the kinds you choose. With Confirm set to Always, hold Shift to answer yourself.", skin .. ": Prompts opens with its text, as it was")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 6 #1)
	local ac = row(P, "check", "autoConfirm")
	-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, so the row shows this help with
	-- a line break where the space between its two sentences was)
	check(ac and ac.text.text == "Auto-Confirm Prompts From BagSmith Actions" and ac.help:IsShown() and ac.help.text == "Answers Yes only right after you do one of these in BagSmith.\nEach one is noted in chat.", skin .. ": Auto-Confirm, with its help")
	local src = {}
	for _, key in ipairs({ "autoConfirmSrcGear", "autoConfirmSrcItem", "autoConfirmSrcJunk", "autoConfirmSrcDE" }) do local w = row(P, "check", key); src[#src + 1] = w and (w.text.text .. "@" .. (w.points[1][4] - ac.points[1][4])) or "?" end
	check(table.concat(src, "|") == "Equipping a Gear Set@18|Clicking an Item in the Bag@18|Selling Junk at a Vendor@18|The Disenchant Helper@18", skin .. ": its four sources, indented under it: " .. table.concat(src, "|"))
	local ck = row(P, "seg", "autoConfirmKey")
	local names = {}
	for _, b in ipairs(ck and ck.btns or {}) do if b:IsShown() then names[#names + 1] = b.label.text .. (b.active and "*" or "") end end
	check(ck and ck.text.text == "Confirm" and table.concat(names, "|") == "Always*|While Holding Shift|While Holding Ctrl|Custom: no key set" and ck.help.text == "Choose when BagSmith answers: always, or only while you hold Shift, Ctrl or a key you pick."
		and ck.points[1][4] - ac.points[1][4] == 18, skin .. ": the Confirm buttons, with their help: " .. table.concat(names, "|"))
	local ev = row(P, "check", "autoConfirmEverywhere")
	check(ev and ev.text.text == "Also Outside BagSmith" and ev.help.text == "Answers the same questions when they come from outside BagSmith too." and ev.points[1][4] - ac.points[1][4] == 18, skin .. ": Also Outside BagSmith, with its help")
	local grp = {}
	for _, key in ipairs({ "autoConfirmEquip", "autoConfirmUse", "autoConfirmEnchant", "autoConfirmRoll" }) do local w = row(P, "check", key); grp[#grp + 1] = w and (w.text.text .. "@" .. (w.points[1][4] - ac.points[1][4])) or "?" end
	check(table.concat(grp, "|") == "Equipping Bind-on-Equip Gear@36|Using or Looting an Item That Binds@36|Replacing or Binding With an Enchant@36|Loot Rolls@36", skin .. ": and its four groups, indented under that: " .. table.concat(grp, "|"))
	check(#shown(P, "check") == 2 + 1 + 4 + 1 + 4 and #shown(P, "bind") == 0, skin .. ": twelve switches on the page now: the card's two and Prompts' ten; no key row until Custom is chosen")
	ac.box:SetChecked(true); click(M, ac.box)
	check(n.db.autoConfirm == true and more(P, "Prompts").summary == "BagSmith answers some for you" and more(P, "Prompts").open, skin .. ": ticking Auto-Confirm turns it on, and the card's line follows")
	click(M, row(P, "seg", "autoConfirmKey").btns[4])
	local bind = shown(P, "bind")[1]
	check(n.db.autoConfirmKey == "custom" and bind and bind.action == "BAGSMITH_CONFIRMKEY" and bind.text.text == "Custom Confirm Key", skin .. ": choosing Custom brings its key row, as before")
	click(M, row(P, "seg", "autoConfirmKey").btns[1])
	check(n.db.autoConfirmKey == "always" and #shown(P, "bind") == 0, skin .. ": and Always takes it away")
	-- pressed again, it folds
	click(M, more(P, "Prompts"))
	check(not more(P, "Prompts").open and not keysShown(P).autoConfirm and #shown(P, "card") == 2, skin .. ": pressed again, Prompts folds")   -- (by design since 2.0.0-beta18: the two plain cards)

	-- Soul Shards to Keep (by design since 2.0.0-beta6: on the plain card with nothing to open; it was the third folded card)
	local st = row(P, "step", "shardKeep")
	check(st and st.text.text == "Soul Shards to Keep" and st.help:IsShown() and st.help.text == SHARD_HELP and st.info.lines[1] == SHARD_INFO and st.value.text == "12" and #shown(P, "step") == 1 and #texts(P) == 1,
		skin .. ": Soul Shards to Keep is there with every card folded, with its help, as it was")
	click(M, st.minus)
	check(n.db.shardKeep == 11 and row(P, "step", "shardKeep").value.text == "11", skin .. ": minus takes one off")
	-- coming back to the page, it is as it was left
	click(M, more(P, "Prompts"))
	P:ShowPage("look"); P:ShowPage("automation"); M.runTimers()
	check(more(P, "Prompts").open and not more(P, "Auto Travel Mode").open, skin .. ": coming back to the page, Prompts is still the open one")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. Search still finds every row, by the name it had
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("look"); M.runTimers()
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	-- the twelve places, by the names their rows had
	local ok, missed = true, {}
	for _, o in ipairs(OPEN) do
		local k = find(o[3])
		local r = toggles(P, "Open My Bags At")
		if not (k[o[1]] == "pill" and r and #pills(r) == 6 and titles(P) == "Results:|Automations" and heads(P) == "Opening & Closing" and #shown(P, "more") == 0) then ok = false; missed[#missed + 1] = o[3] end
	end
	-- (by design since 2.0.0-beta18: under its card's name, Opening & Closing; it was found under Auto-Open and Auto-Close,
	-- the heading it had until 2.0, which still finds it, below)
	check(ok, skin .. ": from another page, each Auto-Open row's old name finds the Open My Bags At row, whole, under Automations " .. table.concat(missed, ", "))
	ok, missed = true, {}
	for _, t in ipairs(TRAVEL) do
		local k = find(t[3])
		local r = toggles(P, "Step Aside At")
		if not (k[t[1]] == "pill" and r and #pills(r) == 6 and titles(P) == "Results:|Automations" and heads(P) == "Auto Travel Mode" and #shown(P, "more") == 0 and #shown(P, "caption") == 0) then ok = false; missed[#missed + 1] = t[3] end
	end
	check(ok, skin .. ": each Leave Travel Mode row's old name finds the Step Aside At row, under its card's name as a heading (the fold does not count) " .. table.concat(missed, ", "))
	-- by a pill's help, and by its short name
	local k = find("when you land")
	check(k.travelLeaveTaxi == "pill" and not k.autoOpenVendor and heads(P) == "Auto Travel Mode", skin .. ": a pill's help finds its row: when you land")
	k = find("finished or canceled")
	check(k.travelLeaveTrade == "pill", skin .. ": and: finished or canceled")
	k = find("flight paths")
	check(k.travelLeaveTaxi == "pill" and not k.autoOpenVendor, skin .. ": a pill's short name finds its row")
	k = find("mailbox")
	check(k.autoOpenMail == "pill" and not k.travelLeaveBank, skin .. ": Mailbox finds Open My Bags At and not Step Aside At")
	k = find("guild bank")
	check(k.autoOpenGuildBank == "pill" and k.travelLeaveGuildBank == "pill" and heads(P):find("Opening & Closing", 1, true) and heads(P):find("Auto Travel Mode", 1, true), skin .. ": Guild Bank finds both rows")
	-- by the row's own name and its help line
	k = find("open my bags at")
	check(k.autoOpenBank == "pill" and not k.travelLeaveBank and not k.closeOnLeave, skin .. ": Open My Bags At, by its name")
	k = find("step aside")
	check(k.travelLeaveBank == "pill" and not k.autoOpenBank, skin .. ": Step Aside At, by its name")
	k = find("when you visit these")
	check(k.autoOpenBank == "pill" and not k.closeOnLeave, skin .. ": Open My Bags At, by its help line")
	-- a pill in the results is the real thing
	find("Auto-Open at the Mailbox")
	click(M, pill(P, "autoOpenMail"))
	check(n.db.autoOpenMail == false and pill(P, "autoOpenMail").on == false and P:Searching(), skin .. ": a pill in the results works: a click turns Auto-Open at the Mailbox off")
	click(M, pill(P, "autoOpenMail"))
	-- the other rows, by the names and words they had
	k = find("soul shards")
	-- (by design since 2.0.0-beta6: in results it is under Clear Soul Shards, the heading it had until 2.0; beta5's folded card was named Soul Shards)
	check(k.shardKeep == "step" and ("|" .. heads(P) .. "|"):find("|Clear Soul Shards|", 1, true) ~= nil and titles(P):find("Automations", 1, true), skin .. ": soul shards finds Soul Shards to Keep, under Clear Soul Shards: " .. heads(P))
	k = find("clear soul shards")
	check(k.shardKeep == "step" and not k.autoSellJunk and not k.cleanOnOpen and heads(P) == "Clear Soul Shards", skin .. ": so does the old heading, Clear Soul Shards, and only that row")
	k = find("warlocks")
	check(k.shardKeep == "step", skin .. ": and its help: warlocks")
	k = find("soul bag count")
	check(k.shardKeep == "step" and row(P, "step", "shardKeep").info:IsShown(), skin .. ": and the words behind its (i)")
	k = find("auto-confirm")
	check(k.autoConfirm == "check" and heads(P):find("Prompts", 1, true), skin .. ": auto-confirm finds Auto-Confirm Prompts From BagSmith Actions, under Prompts")
	k = find("prompts")
	check(k.autoConfirm == "check" and k.autoConfirmKey == "seg" and k.autoConfirmEverywhere == "check" and k.autoConfirmSrcGear == "check" and k.autoConfirmRoll == "check", skin .. ": prompts finds the whole Prompts card")
	k = find("loot rolls")
	check(k.autoConfirmRoll == "check" and k.autoConfirmEverywhere == "check", skin .. ": Loot Rolls is found, with the setting it belongs to")
	k = find("while holding ctrl")
	check(k.autoConfirmKey == "seg", skin .. ": the Confirm buttons by an option's name")
	k = find("clean up bags when opened")
	check(k.cleanOnOpen == "check" and heads(P) == "Cleanup & Junk", skin .. ": Clean Up Bags When Opened, under the plain card's name (by design since 2.0.0-beta18: Cleanup & Junk, was Bag Cleanup)")
	k = find("except in combat")
	check(k.cleanOnOpen == "check" and row(P, "check", "cleanOnOpen").info:IsShown(), skin .. ": and by its help, though the help is behind an (i)")
	k = find("sell junk")
	check(k.autoSellJunk == "check", skin .. ": Sell Junk Automatically at Vendors")
	k = find("buy back")
	check(k.autoSellJunk == "check", skin .. ": and by its help")
	k = find("when i leave")
	check(k.closeOnLeave == "seg" and heads(P):find("^Opening & Closing") and not k.cleanOnOpen, skin .. ": When I Leave, under its card's name (by design since 2.0.0-beta18: Opening & Closing): " .. heads(P))
	k = find("close if auto-opened")
	check(k.closeOnLeave == "seg", skin .. ": and by an option's name")
	-- the headings the page had
	k = find("auto-open and auto-close")
	check(k.autoOpenVendor == "pill" and k.closeOnLeave == "seg" and not k.cleanOnOpen and heads(P) == "Opening & Closing", skin .. ": the old heading Auto-Open and Auto-Close finds its two rows, as it did (by design since 2.0.0-beta18: under Opening & Closing)")
	k = find("auto-close")
	check(k.autoOpenVendor == "pill" and k.closeOnLeave == "seg", skin .. ": so does auto-close alone, a word no row has")
	k = find("bag cleanup")
	-- (while searching, Sell Junk keeps the heading it had, Vendors, as the two rows under it keep theirs)
	check(k.cleanOnOpen == "check" and not k.autoSellJunk and not k.closeOnLeave and not k.autoOpenVendor and heads(P) == "Cleanup & Junk", skin .. ": Bag Cleanup finds Clean Up, the row that heading always held (by design since 2.0.0-beta18: under Cleanup & Junk)")
	k = find("vendors")
	check(k.autoSellJunk == "check" and ("|" .. heads(P) .. "|"):find("|Vendors|", 1, true) ~= nil, skin .. ": Vendors finds Sell Junk under its old heading: " .. heads(P))
	k = find("vendors")
	check(k.autoSellJunk == "check" and k.autoOpenVendor == "pill" and k.travelLeaveVendor == "pill", skin .. ": Vendors finds Sell Junk and both rows of places")
	k = find("auto travel mode")
	check(k.travelLeaveBank == "pill" and k.travelLeaveTrade == "pill" and #texts(P) == 1 and texts(P)[1]:find("^Travel Mode is a compact view"), skin .. ": Auto Travel Mode finds its card whole, text and all")
	k = find("automations")
	local every = true
	for _, key in ipairs({ "cleanOnOpen", "autoSellJunk", "autoOpenVendor", "closeOnLeave", "travelLeaveTaxi", "autoConfirm", "autoConfirmRoll", "shardKeep" }) do if not k[key] then every = false end end
	-- (by design since 2.0.0-beta18: the two cards' names, Cleanup & Junk and Opening & Closing)
	check(every and heads(P) == "Cleanup & Junk|Vendors|Clear Soul Shards|Opening & Closing|Auto Travel Mode|Prompts", skin .. ": the page's name finds all of it, under the headings it always had, in the 1.9.1 order (by design since 2.0.0-beta6: Clear Soul Shards third; beta5 had Soul Shards last): " .. heads(P))
	-- nothing of the page for a word it does not have, and the search ends as before
	k = find("zzqx")
	check(next(k) == nil, skin .. ": (a word no setting has finds nothing)")
	P:SetQuery(""); M.runTimers()
	check(not P:Searching() and P.page == "look" and #shown(P, "toggles") == 0, skin .. ": clearing the box is back on the page it started from")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

do
	-- what a row of round toggles is searched by, word by word: its name, its help line, and each pill's short name,
	-- full name and help. (On the page every short name is also in its pill's full name, so here is a row where no
	-- word is in two places. The row is drawn only when the words being searched for are among its own.)
	local n, M, P = boot("modern")
	local function drawn(word)
		P:ShowPage("look"); M.runTimers()
		P.filter = { words = { word }, pageShown = true }
		P:Toggles("Harbor", { { key = "autoOpenVendor", label = "Zeppelin", tip = "By Airship", tipHelp = "Leaves hourly." }, { key = "autoOpenMail", label = "Tram", tip = "Underground" } }, "Ways across the sea.")
		P.filter = nil
		return toggles(P, "Harbor") ~= nil
	end
	check(drawn("harbor"), "a row of round toggles is searched by its name")
	check(drawn("across"), "by its help line")
	check(drawn("zeppelin") and drawn("tram"), "by a pill's short name, the first or a later one")
	check(drawn("airship") and drawn("underground"), "by a pill's full name, what pointing at it says")
	check(drawn("hourly"), "by a pill's help")
	check(not drawn("gryphon") and not drawn("autoopenvendor"), "and by nothing else: not a word it does not have, nor a setting's key")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. Links to the headings the page had still land
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local cardTop
	-- (by design since 2.0.0-beta6: Clear Soul Shards lands on the plain card with the others; it opened a folded card)
	-- (by design since 2.0.0-beta18: the plain card is two; the headings of the first land on the first, Auto-Open and
	-- Auto-Close on the second, Opening & Closing, as do the two cards' own names)
	local second
	for _, h in ipairs({ "Bag Cleanup", "Vendors", "Clear Soul Shards", "Cleanup & Junk", "Auto-Open and Auto-Close", "auto-open and auto-close", "Opening & Closing" }) do
		P:ShowPage("look"); M.runTimers()
		local ok, y = P:Open("automation", h)
		M.runTimers()
		local cs = shown(P, "card")
		table.sort(cs, function(x, z) return top(x) < top(z) end)
		local isSecond = h:lower():find("auto%-open") ~= nil or h == "Opening & Closing"
		local c = cs[isSecond and 2 or 1]
		check(ok and y and P.page == "automation" and c and y == top(c) and #cs == 2 and not more(P, "Auto Travel Mode").open and not more(P, "Prompts").open,
			skin .. ": a link to Automations > " .. h .. " lands on the " .. (isSecond and "second" or "first") .. " plain card, and opens nothing")
		if isSecond then second = second or y; check(y == second, skin .. ": (the same place for each on the second: " .. tostring(y) .. ")")
		else cardTop = cardTop or y; check(y == cardTop, skin .. ": (the same place for each: " .. tostring(y) .. ")") end
	end
	for _, link in ipairs({ { "Prompts", "Prompts" }, { "Auto Travel Mode", "Auto Travel Mode" } }) do
		P:ShowPage("look"); M.runTimers()
		local ok, y = P:Open("automation", link[1])
		M.runTimers()
		local m = more(P, link[2])
		local open = 0
		for _, w in ipairs(shown(P, "more")) do if w.open then open = open + 1 end end
		check(ok and y and m and m.open and open == 1 and y == top(m) and y > cardTop, skin .. ": a link to Automations > " .. link[1] .. " opens " .. link[2] .. ", only that, and lands on it")
	end
	check(keysShown(P).shardKeep == "step" and pill(P, "travelLeaveBank") ~= nil, skin .. ": (and Soul Shards to Keep is there, on the plain card, whichever is open)")
	local ok, y = P:Open("automation", "Prompts")
	check(ok and y and pill(P, "travelLeaveBank") == nil and keysShown(P).autoConfirm == "check", skin .. ": a link to another card folds the one a link opened")
	ok, y = P:Open("automation", "No Such Heading")
	check(ok and y == nil and P.page == "automation", skin .. ": (a heading the page does not have leaves it at the top, as before)")
	ok = P:Open("automation")
	check(ok and P.page == "automation" and toggles(P, "Open My Bags At") ~= nil, skin .. ": and a link to the page alone opens it")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 8. Every setting the page had is still there, under its key, saving what it saved
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("automation"); M.runTimers()
	allOpen(P, M)
	local k = keysShown(P)
	-- the page as it was before this beta: every key it showed, and the kind of row each was
	local WAS = { cleanOnOpen = "check", autoSellJunk = "check", shardKeep = "step", closeOnLeave = "seg",
		autoOpenVendor = "check", autoOpenMail = "check", autoOpenTrade = "check", autoOpenAH = "check", autoOpenBank = "check", autoOpenGuildBank = "check",
		travelLeaveBank = "check", travelLeaveGuildBank = "check", travelLeaveAH = "check", travelLeaveVendor = "check", travelLeaveTaxi = "check", travelLeaveTrade = "check",
		autoConfirm = "check", autoConfirmSrcGear = "check", autoConfirmSrcItem = "check", autoConfirmSrcJunk = "check", autoConfirmSrcDE = "check", autoConfirmKey = "seg",
		autoConfirmEverywhere = "check", autoConfirmEquip = "check", autoConfirmUse = "check", autoConfirmEnchant = "check", autoConfirmRoll = "check" }
	local PILLS = {}
	for _, o in ipairs(OPEN) do PILLS[o[1]] = true end
	for _, t in ipairs(TRAVEL) do PILLS[t[1]] = true end
	local missing, wrong, count = {}, {}, 0
	for key, was in pairs(WAS) do
		count = count + 1
		if not k[key] then missing[#missing + 1] = key
		elseif k[key] ~= (PILLS[key] and "pill" or was) then wrong[#wrong + 1] = key .. "=" .. k[key] end
	end
	table.sort(missing); table.sort(wrong)
	check(count == 27 and #missing == 0 and #wrong == 0, skin .. ": with every card open, each of the page's 27 settings is there under its key; the twelve places are pills, the rest the rows they were " .. table.concat(missing, ",") .. " " .. table.concat(wrong, ","))
	local extra = {}
	for key in pairs(k) do if not WAS[key] then extra[#extra + 1] = key end end
	check(#extra == 0, skin .. ": and no setting the page did not have: " .. table.concat(extra, ","))
	-- the twelve places are no longer switches on lines of their own
	local asCheck = 0
	for key in pairs(PILLS) do if row(P, "check", key) then asCheck = asCheck + 1 end end
	check(asCheck == 0 and #shown(P, "toggles") == 2 and #shown(P, "check") == 12, skin .. ": the twelve places are on two rows of pills, not twelve lines")
	-- each saves a plain true or false under its own key, and nothing else changes
	local function snapshot() local t = {}; for key in pairs(WAS) do t[key] = n.db[key] end; return t end
	local okSave = true
	for key in pairs(PILLS) do
		local before = snapshot()
		click(M, pill(P, key))
		local after = snapshot()
		for other in pairs(WAS) do
			if other == key then if not (before[key] == true and after[key] == false) then okSave = false end
			elseif before[other] ~= after[other] then okSave = false end
		end
		click(M, pill(P, key))
		if n.db[key] ~= true then okSave = false end
	end
	check(okSave, skin .. ": a click on a pill saves false, then true, under its own key, and touches no other setting")
	-- the help texts, word for word, wherever each now is
	check(row(P, "check", "cleanOnOpen").info.lines[1] == CLEAN_HELP and row(P, "check", "autoSellJunk").help.text == SELL_HELP and row(P, "step", "shardKeep").help.text == SHARD_HELP and row(P, "step", "shardKeep").info.lines[1] == SHARD_INFO
		and row(P, "seg", "closeOnLeave").help.text == LEAVE_HELP and toggles(P, "Open My Bags At").help.text == "BagSmith opens your bags when you visit these, and closes them when you leave.",
		skin .. ": every help text of the card, Soul Shards to Keep's among them, is still there, word for word")
	-- both open at once (a test's doing): each on its own card, in order (by design since 2.0.0-beta6: three cards with the plain one, Soul Shards to Keep on that; it was four)
	check(#shown(P, "card") == 4 and top(row(P, "step", "shardKeep")) < top(toggles(P, "Open My Bags At")) and top(toggles(P, "Step Aside At")) < top(row(P, "check", "autoConfirm")), skin .. ": (both held open: Auto Travel Mode, then Prompts, each on its card)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- what a pill saves is what the switch saved: a profile from before this beta reads the same
	local n, M, P = boot("modern", { autoOpenTrade = false, travelLeaveTaxi = false, travelLeaveVendor = false, shardKeep = 5, autoConfirm = true, closeOnLeave = "never", cleanOnOpen = true })
	P:ShowPage("automation"); M.runTimers()
	check(said(toggles(P, "Open My Bags At")) == "Vendors*|Mailbox*|Trading|Auction House*|Bank*|Guild Bank*" and row(P, "check", "cleanOnOpen").box:GetChecked() == true and row(P, "seg", "closeOnLeave").btns[3].active,
		"a saved profile: the pills and the card's rows show what it holds")
	-- (by design since 2.0.0-beta6: two lines, and the shards kept on the row itself)
	check(mores(P) == "Auto Travel Mode = Full bags at 4 of six places | Prompts = BagSmith answers some for you" and row(P, "step", "shardKeep").value.text == "5", "and the two lines and Soul Shards to Keep say so: " .. mores(P))
	click(M, more(P, "Auto Travel Mode"))
	check(said(toggles(P, "Step Aside At")) == "Bank*|Guild Bank*|Auction House*|Vendors|Flight Paths|Trading*", "Step Aside At too: " .. said(toggles(P, "Step Aside At")))
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. The pages this did not touch are as they were
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:ShowPage("general"); M.runTimers()
	-- (by design since 2.0.0-beta8: General is redone, as Automations was in this beta: no headed card, how BagSmith
	-- opens on a plain card, and its other three cards folded under the names they had. It was laid out as it had
	-- been until then: three or more headed cards and no More cards. It still has no round toggles. The redone page is
	-- read in core_2_0_0_beta8_system_tests.lua.)
	check(#shown(P, "head") == 0 and mores(P) == "Tooltips = All three on | Blizzard's Interface = Bank window replaced, bag bar shown | Notices = Login message on, What's New on"
		and #shown(P, "toggles") == 0 and #shown(P, "pagetitle") == 1 and #shown(P, "card") == 1 and row(P, "check", "replaceBlizzardBags") ~= nil and texts(P)[1] == "How BagSmith opens, what it adds to tooltips, and what it tells you.",
		"General is redone since beta8: no headed cards, three More cards, no round toggles: " .. mores(P))
	P:ShowPage("look"); M.runTimers()
	-- (by design since 2.0.0-beta10: sheets are called tabs, so Style's third More card, Sheet Tabs, is named Tabs;
	-- what it holds and its line are as they were)
	-- (by design since 2.0.0-beta15, Shweep: "also move Tabs just under More": Tabs is the first of Style's folded cards; it stood third)
	-- (by design since 2.0.0-beta18, Shweep's notes of 1 Dec: Tabs to the Tabs page, List View Rows to Columns, Full-Width
	-- Recent and Pinned to the sections they act on, Show Empty Slots under Icons View Layout, and "Size and Text" renamed
	-- ("#3 and can use an ampersand"): Style keeps one More card)
	check(mores(P) == "Scale, Text Size & Font = Scale 100%, text 100%, Default Font"
		and #shown(P, "toggles") == 0 and texts(P)[1] == "The look of your bags, bank and helpers.", "Style is as it was: " .. mores(P))
	P:ShowPage("window"); M.runTimers()
	check(#shown(P, "more") == 6 and #shown(P, "toggles") == 0 and row(P, "check", "lockWindows") ~= nil, "so is Windows")   -- (by design since 2.5.0-beta4: six folded cards, Controller among them)
	P:ShowPage("loothelper"); M.runTimers()
	-- (by design since 2.0.0-beta8: the Loot Helper's page is redone too: its two lists are folded More cards. It had
	-- no More cards until then. No round toggles, and its switch is where it was, on the page.)
	check(mores(P) == "Loot Exclusion List = Empty | Protected Items = None yet" and #shown(P, "head") == 0 and #shown(P, "toggles") == 0 and row(P, "check", "makeRoom") ~= nil, "and the Loot Helper's page, redone since beta8 with two More cards: " .. mores(P))
	-- the Automations page's place in the list, and its name
	local at
	for i, b in ipairs(P.navButtons) do if b.page == "automation" then at = b end end
	check(at and at.text.text == "Automations" and at:IsShown(), "Automations is where it was in the list")
	check((n.errors or 0) == 0, "no errors")
end
