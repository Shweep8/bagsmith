-- ======== 2.0.0-beta6 (Shweep, 29 Nov US Eastern, on beta5: "third row on top card, build") ========
-- His four points on the two pages beta5 redid:
--   (1) "move soul shards back up again"; "third row on top card". Soul Shards to Keep is the third row of
--       Automations' plain card, right after Sell Junk, as his 1.9.1 order had it. Beta5 had put it last, in a folded
--       card of its own. Who it is for shows under the row; the rest of its help is behind an (i), every word.
--   (2) "can quest items also be a skeleton under rarity borders?" Gold Frame for Quest Items is a row of two picture
--       cards on Item Icons' plain card, right under Rarity Borders. Beta5 had moved it into Marks as a switch. The
--       same key, true or false as before.
--   (3) "I do think slightly toned down color-wise": the rarity colors in Item Icons' drawings are quieter than the
--       game's own, and still plainly each rarity's color. The quest frame's gold with them.
--   (4) "I do think the round toggles could look a tad crisper": a pill's round pieces are BagSmith's own discs, whose
--       rim is one texel soft, and every piece is a whole number of screen pixels at the scale it is shown at.
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.

local DISC, DOT, FLAT = "Interface\\AddOns\\BagSmith\\Media\\ui-disc.tga", "Interface\\AddOns\\BagSmith\\Media\\ui-disc-small.tga", "Interface\\Buttons\\WHITE8X8"
local MASK = "Interface\\CharacterFrame\\TempPortraitAlphaMask"
-- o.factor: how many UI units one screen pixel is (the mock's own is 768 / 1080); o.noPixelUtil: a client without
-- PixelUtil; o.screen: that client's screen height, or none
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	if o.factor then _G.PixelUtil = { GetPixelToUIUnitFactor = function() return o.factor end } end
	if o.noPixelUtil then _G.PixelUtil = nil; _G.GetPhysicalScreenSize = o.screen and function() return o.screen * 16 / 9, o.screen end or nil end
	-- textures that keep a height set alone (the mock's forget it): a pill's bars have one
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
local function toggles(P, label) for _, w in ipairs(P.pools.toggles or {}) do if w:IsShown() and w.label == label then return w end end end
local function pills(r) local t = {}; for _, b in ipairs(r and r.pills or {}) do if b:IsShown() then t[#t + 1] = b end end; return t end
local function card(P, key, value) local r = row(P, "pick", key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local function cardNames(r)
	local names = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	return table.concat(names, "|")
end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function keysShown(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	for _, w in ipairs(shown(P, "toggles")) do for _, b in ipairs(pills(w)) do t[b.key] = "pill" end end
	return t
end
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function under(P, w)
	local best
	for _, h in ipairs(shown(P, "head")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function near(a, b, eps) return math.abs(a - b) < (eps or 1e-9) end

local SHARD_HELP = "|cff8788eeWarlocks|r only."
local SHARD_INFO = "Soul Shards are only cleared when you click Clear Shards (on their section in your bags) or use the Loot Helper, and you always keep this many. Shards in your soul bag count toward it and are never cleared."
-- the row's help as it was through 1.12.1 and beta5, one text under the row
local SHARD_WAS = "|cff8788eeWarlocks|r only. Soul Shards are only cleared when you click Clear Shards (on their section in your bags) or use the Loot Helper, and you always keep this many. Shards in your soul bag count toward it and are never cleared."
-- (by design since 2.0.0-beta7, Shweep on "Quest items get a gold frame, whatever Rarity Borders is set to.": "the
-- second half of that is so confusing"; the line he chose)
local QUEST_HELP = "Shows a gold frame on quest items."

------------------------------------------------------------------------
-- 1. Soul Shards to Keep: the third row of Automations' plain card
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("automation"); M.runTimers()
	local st = row(P, "step", "shardKeep")
	check(st and #shown(P, "step") == 1 and st.text.text == "Soul Shards to Keep" and st.value.text == "0", skin .. ": Soul Shards to Keep is on the page with every card folded")
	-- (by design since 2.0.0-beta18, Shweep: "Agreed": the plain card is two, Cleanup & Junk and Opening & Closing; Soul Shards
	-- to Keep is the first card's third and last row, and its search heading and links follow the cards' names)
	check(mores(P) == "Auto Travel Mode = Full bags at all six places | Prompts = BagSmith answers none for you" and more(P, "Soul Shards") == nil and #shown(P, "card") == 2,
		skin .. ": and there is no Soul Shards card: the folded ones are Auto Travel Mode and Prompts: " .. mores(P))
	-- third: after Clean Up and Sell Junk, before the places and When I Leave, all on the one card
	local cs = shown(P, "card")
	table.sort(cs, function(x, z) return top(x) < top(z) end)
	local cardF, cardG = cs[1], cs[2]
	local a, b, c, d, e = top(row(P, "check", "cleanOnOpen")), top(row(P, "check", "autoSellJunk")), top(st), top(toggles(P, "Open My Bags At")), top(row(P, "seg", "closeOnLeave"))
	check(top(cardF) < a and a < b and b < c and c < top(cardF) + cardF:GetHeight() and top(cardF) + cardF:GetHeight() <= top(cardG) and top(cardG) < d and d < e and e < top(cardG) + cardG:GetHeight(),
		skin .. ": it is the first card's third row: Clean Up, Sell Junk, Soul Shards to Keep; then Open My Bags At, When I Leave on the second")
	check(c == b + row(P, "check", "autoSellJunk"):GetHeight() and left(st) == left(row(P, "check", "autoSellJunk")) and #shown(P, "sep") == 3, skin .. ": right under Sell Junk, in line with it, a hairline between each row and the next on each card")
	-- its help: who it is for under the row, the rest behind an (i), and together every word it had
	check(st.help:IsShown() and st.help.text == SHARD_HELP, skin .. ": under it, who it is for: " .. tostring(st.help.text))
	check(st.info and st.info:IsShown() and st.info.title == "Soul Shards to Keep" and #st.info.lines == 1 and st.info.lines[1] == SHARD_INFO, skin .. ": and the rest of its help behind an (i)")
	check(st.help.text .. " " .. st.info.lines[1] == SHARD_WAS, skin .. ": the two together are its help as it was, word for word")
	check(st.info.points[1][1] == "LEFT" and st.info.points[1][2] == st.text and st.info.points[1][4] == #"Soul Shards to Keep" * 6 + 6, skin .. ": the (i) sits right after the row's name")
	-- it works as it did: plus, minus, a typed number, and never below zero
	click(M, st.plus); click(M, row(P, "step", "shardKeep").plus)
	check(n.db.shardKeep == 2 and row(P, "step", "shardKeep").value.text == "2", skin .. ": plus twice keeps two")
	click(M, row(P, "step", "shardKeep").minus)
	check(n.db.shardKeep == 1 and row(P, "step", "shardKeep").value.text == "1", skin .. ": minus takes one off")
	local box = row(P, "step", "shardKeep").value
	box:SetText("7"); box:GetScript("OnEnterPressed")(box); M.runTimers()
	check(n.db.shardKeep == 7 and row(P, "step", "shardKeep").value.text == "7", skin .. ": a typed number is kept: " .. tostring(n.db.shardKeep))
	n:Set("shardKeep", 0); M.runTimers()
	click(M, row(P, "step", "shardKeep").minus)
	check(n.db.shardKeep == 0, skin .. ": and it does not go below none")
	-- opening a folded card leaves it where it is
	click(M, more(P, "Prompts"))
	check(row(P, "step", "shardKeep") and top(row(P, "step", "shardKeep")) == c and top(row(P, "step", "shardKeep")) < top(more(P, "Auto Travel Mode")) and keysShown(P).autoConfirm == "check", skin .. ": opening Prompts leaves it where it is, above every card")
	click(M, more(P, "Prompts"))
	check((n.errors or 0) == 0, skin .. ": no errors")
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- search and links
	local n, M, P = boot(skin)
	P:ShowPage("look"); M.runTimers()
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	local k = find("soul shards to keep")
	check(k.shardKeep == "step" and under(P, row(P, "step", "shardKeep")) == "Clear Soul Shards" and not k.autoSellJunk and not k.cleanOnOpen, skin .. ": searched by name it is found alone, under Clear Soul Shards, the heading it had until 2.0: " .. heads(P))
	k = find("clear soul shards")
	check(k.shardKeep == "step" and heads(P) == "Clear Soul Shards", skin .. ": the heading's own name finds it")
	k = find("warlocks")
	check(k.shardKeep == "step" and row(P, "step", "shardKeep").help.text == SHARD_HELP, skin .. ": the word under the row finds it")
	k = find("loot helper")
	check(k.shardKeep == "step" and row(P, "step", "shardKeep").info:IsShown(), skin .. ": and so do the words behind its (i)")
	k = find("never cleared")
	check(k.shardKeep == "step", skin .. ": to the last of them")
	k = find("automations")
	check(heads(P) == "Cleanup & Junk|Vendors|Clear Soul Shards|Opening & Closing|Auto Travel Mode|Prompts" and k.shardKeep == "step",   -- (by design since 2.0.0-beta18: the cards' names)
		skin .. ": the whole page in results: Bag Cleanup, Vendors and Clear Soul Shards first, as on 18 Nov: " .. heads(P))
	k = find("vendors")
	check(k.autoSellJunk == "check" and not k.shardKeep, skin .. ": Vendors still finds Sell Junk, and not the row under it")
	k = find("bag cleanup")
	check(k.cleanOnOpen == "check" and not k.shardKeep and not k.autoSellJunk, skin .. ": Bag Cleanup still finds Clean Up alone")
	k = find("auto-open and auto-close")
	check(k.autoOpenVendor == "pill" and k.closeOnLeave == "seg" and not k.shardKeep, skin .. ": Auto-Open and Auto-Close still finds its two rows, and not the row above them")
	P:SetQuery(""); M.runTimers()
	-- a link to the heading it had lands on the plain card, with the others, and opens nothing
	local ok, y = P:Open("automation", "Clear Soul Shards")
	M.runTimers()
	local cs2 = shown(P, "card")
	table.sort(cs2, function(x, z) return top(x) < top(z) end)
	local cardF = cs2[1]
	check(ok and y and y == top(cardF) and #cs2 == 2 and row(P, "step", "shardKeep") ~= nil and not more(P, "Prompts").open and not more(P, "Auto Travel Mode").open,
		skin .. ": a link to Automations > Clear Soul Shards lands on the plain card and opens nothing")
	local ok2, y2 = P:Open("automation", "Vendors")
	check(ok2 and y2 == y, skin .. ": the same place as a link to Vendors")
	local ok3, y3 = P:Open("automation", "clear soul shards")
	check(ok3 and y3 == y, skin .. ": in any case")
	local ok4, y4 = P:Open("automation", "Soul Shards")
	check(ok4 and y4 == nil and P.page == "automation", skin .. ": (beta5's card name, which no release had, is not a heading: the page opens at its top)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- a saved number shows on the row
	local n, M, P = boot("modern", { shardKeep = 5 })
	P:ShowPage("automation"); M.runTimers()
	check(row(P, "step", "shardKeep").value.text == "5" and n.db.shardKeep == 5, "a profile that keeps five shows five")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 2. Gold Frame for Quest Items: two picture cards, right under Rarity Borders
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("icons"); M.runTimers()
	local b, q, w = row(P, "pick", "border"), row(P, "pick", "questFrame"), row(P, "pick", "borderWeight")
	-- (by design since 2.3.0-beta4, Shweep: "Rarity, Gold Frame for Quest Items (btw think that is backwards for ease of
	-- skimming), Junk Dimming and Unsable Items all kinda go together": At a Glance holds five picture rows, the quest
	-- frame still right under Rarity Frames, then Dim Junk and Unusable Items, a line, and Icon Frame Weight. Its name is
	-- Quest Item Frame, its subject first; its help and cards are as they were.)
	local dim = row(P, "pick", "__dimJunk")
	check(b and q and w and #shown(P, "pick") == 5 and #shown(P, "check") == 0, skin .. ": At a Glance holds five picture rows, and no switch")
	check(top(b) < top(q) and top(q) < top(w) and top(q) == top(b) + b:GetHeight() and left(q) == left(b) and top(dim) == top(q) + q:GetHeight() and top(w) > top(dim), skin .. ": the quest frame right under Rarity Frames, Dim Junk under it, Icon Frame Weight lower down")
	check(q.text.text == "Quest Item Frame" and q.help:IsShown() and q.help.text == QUEST_HELP, skin .. ": named Quest Item Frame now, with its help")
	check(cardNames(q) == "Gold Frame*|Off" and #q.cards == 2 and q.cards[1].value == true and q.cards[2].value == false, skin .. ": two cards, Gold Frame and Off, whose values are the setting's own true and false: " .. cardNames(q))
	check(q.cards[1]:GetWidth() == 132 and q.cards[2].points[1][4] == 140 and q.cards[1].canvas:GetWidth() == 120 and q.cards[1].canvas:GetHeight() == 56 and q.cards[1].points[1][5] == q.cards[2].points[1][5],
		skin .. ": the cards side by side, the size Rarity Borders' are")
	check(q.cards[1].drawn == 9 and q.cards[2].drawn == 5, skin .. ": each with its drawing: " .. tostring(q.cards[1].drawn) .. " and " .. tostring(q.cards[2].drawn) .. " pieces")
	-- the one in use wears the accent; a press sets it, and saves a plain true or false
	local ar, ag, ab = n.Skins:Accent()
	check(q.cards[1].active and q.cards[1].edge[1].color[1] == ar and q.cards[1].edge[1].color[4] == 1 and not q.cards[2].active and q.cards[2].edge[1].color[4] == 0.7, skin .. ": Gold Frame, on as it starts, has the accent around it")
	local told = {}
	n:OnSignal("SETTINGS_CHANGED", function(key) if key == "questFrame" then told[#told + 1] = tostring(n.db.questFrame) end end)
	click(M, card(P, "questFrame", false))
	check(n.db.questFrame == false and cardNames(row(P, "pick", "questFrame")) == "Gold Frame|Off*", skin .. ": pressing Off saves false, and the accent moves")
	click(M, card(P, "questFrame", true))
	check(n.db.questFrame == true and cardNames(row(P, "pick", "questFrame")) == "Gold Frame*|Off", skin .. ": pressing Gold Frame saves true")
	check(table.concat(told, ",") == "false,true", skin .. ": and each press tells the bags, as ticking the switch did: " .. table.concat(told, ","))
	click(M, card(P, "questFrame", true))
	check(n.db.questFrame == true and card(P, "questFrame", true).active, skin .. ": pressing the one in use leaves it on")
	-- the other two rows are untouched by it
	check(n.db.border == "all" and n.db.borderWeight == "normal" and cardNames(row(P, "pick", "border")) == "All*|Green and Up|Off" and cardNames(row(P, "pick", "borderWeight")) == "Normal*|Bold", skin .. ": Rarity Borders and Icon Border Weight are as they were")
	-- Marks: the green dot and the item level, not the gold frame
	-- (by design since 2.3.0-beta4: Marks is on Corners & Marks, under Item Icons, and has no folded line to read)
	P:ShowPage("iconcorners"); M.runTimers()
	local names = {}
	for _, c in ipairs(shown(P, "check")) do names[#names + 1] = c.key end
	table.sort(names)
	check(table.concat(names, ",") == "iconItemLevel,newdot,newdotClearRecent" and row(P, "color", "iconItemLevelColor") ~= nil, skin .. ": Marks opens to the green dot, Clear Recent, the item level and its color: " .. table.concat(names, ","))
	local seen = 0
	for _, pool in ipairs(POOLS) do for _, r in ipairs(shown(P, pool)) do if r.key == "questFrame" then seen = seen + 1 end end end
	P:ShowPage("icons"); M.runTimers()
	for _, pool in ipairs(POOLS) do for _, r in ipairs(shown(P, pool)) do if r.key == "questFrame" then seen = seen + 1 end end end
	check(seen == 1, skin .. ": the gold frame is on Item Icons once, and not under Marks")
	-- search
	P:ShowPage("look"); M.runTimers()
	local function find(s) P:SetQuery(s); M.runTimers(); return keysShown(P) end
	local k = find("gold frame for quest items")
-- (by design since 2.0.0-beta18, Shweep, of the names offered: "all sounds good": the card is Frames, was Appearance, and
-- that is the heading in results; "appearance" still finds the card, below)
	-- (by design since 2.3.0-beta4: its heading is At a Glance, and its old name still finds it)
	check(k.questFrame == "pick" and under(P, row(P, "pick", "questFrame")) == "At a Glance" and not k.border and not k.newdot, skin .. ": searched by its old name it is found alone, under At a Glance: " .. heads(P))
	check(cardNames(row(P, "pick", "questFrame")) == "Gold Frame*|Off" and row(P, "pick", "questFrame").cards[1].drawn == 9, skin .. ": in the results it is the same two cards")
	click(M, card(P, "questFrame", false))
	check(n.db.questFrame == false and P:Searching(), skin .. ": and a card in the results works")
	n:Set("questFrame", true); M.runTimers()
	k = find("quest items")
	check(k.questFrame == "pick", skin .. ": quest items finds it")
	k = find("appearance")
	check(k.border == "pick" and k.questFrame == "pick" and k.borderWeight == "pick" and not k.iconSize, skin .. ": Appearance finds the card's three rows")
	k = find("marks")
	check(k.newdot == "check" and k.iconItemLevel == "check" and not k.questFrame, skin .. ": Marks finds its rows, and not the gold frame")
	P:SetQuery(""); M.runTimers()
	-- a link to Appearance lands on the card it is on
	local ok, y = P:Open("icons", "Appearance")
	M.runTimers()
	-- (by design since 2.3.0-beta4: Appearance's rows are under At a Glance, and the link lands on that heading)
	local glance
	for _, h in ipairs(shown(P, "head")) do if h.text.text == "At a Glance" then glance = h end end
	check(ok and y and glance and y == top(glance) and y < top(row(P, "pick", "questFrame")), skin .. ": a link to Item Icons > Appearance lands on At a Glance, which holds it")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- what is saved is what the switch saved: a profile with it off, and one that never set it
	local n, M, P = boot("modern", { questFrame = false })
	P:ShowPage("icons"); M.runTimers()
	check(n.db.questFrame == false and cardNames(row(P, "pick", "questFrame")) == "Gold Frame|Off*", "a profile with the gold frame off shows Off")
	rawset(n.db, "questFrame", nil)
	P:Refresh(); M.runTimers()
	check(cardNames(row(P, "pick", "questFrame")) == "Gold Frame*|Off", "a profile that never set it shows Gold Frame, as the bags draw it")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- the two drawings
	local n, M, P = boot("modern")
	local pics = P.PICTURES
	local on, off = pics.questFrame[true](), pics.questFrame[false]()
	local function by(spec, tone) local t = {}; for _, r in ipairs(spec) do if r[5] == tone then t[#t + 1] = r end end; return t end
	local plain = pics.border.off()
	local sameOff = #off == #plain
	for i, r in ipairs(off) do for j = 1, 5 do if plain[i] and r[j] ~= plain[i][j] then sameOff = false end end end
	check(#off == 5 and #by(off, "block") == 5 and sameOff, "Off: the five bare icons of Rarity Borders' Off, in the same places")
	local blocks, gold = by(on, "block"), by(on, "quest")
	check(#on == 9 and #blocks == 5 and #gold == 4, "Gold Frame: the five icons, and a frame of four sides in the quest gold")
	local others = true
	for _, i in ipairs({ 1, 2, 4, 5 }) do for j = 1, 4 do if blocks[i][j] ~= plain[i][j] then others = false end end end
	check(others and blocks[3][1] == plain[3][1] + 2 and blocks[3][2] == plain[3][2] + 2 and blocks[3][3] == 12 and blocks[3][4] == 12, "the frame is on the middle icon only, whose picture sits inside it; the other four are bare")
	local x0, y0, x1, y1 = 999, 999, 0, 0
	local thin = 99
	for _, r in ipairs(gold) do
		x0, y0, x1, y1 = math.min(x0, r[1]), math.min(y0, r[2]), math.max(x1, r[1] + r[3]), math.max(y1, r[2] + r[4])
		thin = math.min(thin, r[3], r[4])
	end
	check(x0 == plain[3][1] and y0 == plain[3][2] and x1 == plain[3][1] + 16 and y1 == plain[3][2] + 16 and thin == 2, "the frame is the icon's own size, two thick, as a rarity border is")
	check(x0 == 120 - x1 and y0 == 56 - y1, "and it is in the middle of the card")
	local inside = true
	for _, spec in ipairs({ on, off }) do for _, r in ipairs(spec) do if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 or r[6] or r[7] then inside = false end end end
	check(inside, "every piece inside the 120 by 56 field, square and flat")
	local n1 = 0
	for _ in pairs(pics.questFrame) do n1 = n1 + 1 end
	check(n1 == 2, "two drawings, under true and false")
	-- on the page: the frame's pieces in the quest tone's color
	P:ShowPage("icons"); M.runTimers()
	local c = card(P, "questFrame", true)
	local qr, qg, qb, qa = P.ToneColor("quest")
	local colored, count = true, 0
	for _, px in ipairs(c.px) do
		if px:IsShown() and px.tone == "quest" then
			count = count + 1
			if not (px.color[1] == qr and px.color[2] == qg and px.color[3] == qb and px.color[4] == 1 and px.texture == FLAT) then colored = false end
		end
	end
	check(count == 4 and colored and qa == 1, "on the page the frame's four pieces are the quest gold, solid")
	local none = true
	for _, px in ipairs(card(P, "questFrame", false).px) do if px:IsShown() and px.tone ~= "block" then none = false end end
	check(none, "and Off's card has no gold on it")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 3. The rarity colors in the drawings, toned down
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	local Q = { [0] = { 0.62, 0.62, 0.62 }, { 1, 1, 1 }, { 0.12, 1, 0 }, { 0, 0.44, 0.87 }, { 0.64, 0.21, 0.93 } }
	C_Item.GetItemQualityColor = function(q) return unpack(Q[q]) end
	local tr, tg, tb = n.Skins:Color("text")
	local bg = n.Skins:Current().bg
	check(P.TONE_SOFT.text == 0.25 and P.TONE_SOFT.back == 0.2, skin .. ": a quarter of the way to the text color, then a fifth of the way to the window's")
	local function soft(c)
		local r, g, b = c[1] + (tr - c[1]) * 0.25, c[2] + (tg - c[2]) * 0.25, c[3] + (tb - c[3]) * 0.25
		return r + (bg[1] - r) * 0.2, g + (bg[2] - g) * 0.2, b + (bg[3] - b) * 0.2
	end
	local function dist(a, b) return math.abs(a[1] - b[1]) + math.abs(a[2] - b[2]) + math.abs(a[3] - b[3]) end
	local exact, solid, quieter, own = true, true, true, true
	local got = {}
	for q = 0, 4 do
		local r, g, b, a = P.ToneColor("q" .. q)
		local wr, wg, wb = soft(Q[q])
		got[q] = { r, g, b }
		if not (near(r, wr) and near(g, wg) and near(b, wb)) then exact = false end
		if a ~= 1 then solid = false end
		-- quieter: not the game's color, and no channel brighter than the brighter of the game's and the text's
		if dist(got[q], Q[q]) < 0.05 then quieter = false end
		for i = 1, 3 do if got[q][i] > math.max(Q[q][i], ({ tr, tg, tb })[i]) + 1e-9 then quieter = false end end
		-- its own: nearer the game's color than the text's or the window's
		if q >= 2 and not (dist(got[q], Q[q]) < dist(got[q], { tr, tg, tb }) and dist(got[q], Q[q]) < dist(got[q], bg)) then own = false end
	end
	check(exact, skin .. ": each rarity's tone is the game's color blended that far")
	check(solid, skin .. ": solid, so a frame's sides do not show where they cross at its corners")
	check(quieter, skin .. ": each is quieter than the game's color")
	check(own, skin .. ": and green, blue and purple are still nearer their own color than the text's or the window's")
	check(got[2][2] > got[2][1] and got[2][2] > got[2][3] and got[3][3] > got[3][2] and got[3][2] > got[3][1] and got[4][3] > got[4][1] and got[4][1] > got[4][2],
		skin .. ": green is still green, blue blue and purple purple")
	check(got[1][1] > got[0][1] and got[0][1] > bg[1] + 0.3 and near(got[0][1], got[0][2], 0.02), skin .. ": white is still the lightest and grey a grey, both well clear of the window")
	-- the quest gold: Buttons.lua's, the same way
	local r, g, b, a = P.ToneColor("quest")
	local wr, wg, wb = soft({ 1, 0.82, 0 })
	check(near(r, wr) and near(g, wg) and near(b, wb) and a == 1 and r > g and g > b and b < 0.3, skin .. ": the quest frame's tone is the bags' gold made quieter the same way, still a gold")
	-- it follows the game's colors, not a table of its own
	C_Item.GetItemQualityColor = function() return 0.2, 0.4, 0.6 end
	local r5, g5, b5 = P.ToneColor("q3")
	local w5r, w5g, w5b = soft({ 0.2, 0.4, 0.6 })
	check(near(r5, w5r) and near(g5, w5g) and near(b5, w5b), skin .. ": a rarity's tone follows what the game says its color is")
	C_Item.GetItemQualityColor = function() return nil end
	local r6, g6, b6, a6 = P.ToneColor("q2")
	local w6r, w6g, w6b = soft({ 1, 1, 1 })
	check(near(r6, w6r) and near(g6, w6g) and near(b6, w6b) and a6 == 1, skin .. ": and a client that gives none draws it as white would be, without failing")
	C_Item.GetItemQualityColor = function(q) return unpack(Q[q]) end
	-- the tones nothing was said about are as they were
	local ar, ag, ab = n.Skins:Accent()
	local lr, lg, lb = n.Skins:Color("line")
	local e1, e2, e3, e4 = P.ToneColor("edge")
	local a1, a2, a3, a4 = P.ToneColor("accent")
	local _, _, _, f4 = P.ToneColor("accentfill")
	local g1, _, _, g4 = P.ToneColor("glow1")
	local _, _, _, h4 = P.ToneColor("glow2")
	local k1, k2, k3, k4 = P.ToneColor("block")
	local _, _, _, bar = P.ToneColor("bar")
	local _, _, _, dim = P.ToneColor("dim")
	local _, _, _, faint = P.ToneColor("faint")
	local p1, _, _, p4 = P.ToneColor("panel")
	check(e1 == lr and e2 == lg and e3 == lb and e4 == 0.9 and a1 == ar and a2 == ag and a3 == ab and a4 == 0.9 and f4 == 0.14 and g1 == ar and g4 == 0.55 and h4 == 0.3
		and k1 == tr and k2 == tg and k3 == tb and k4 == 0.24 and bar == 0.38 and dim == 0.16 and faint == 0.09 and p1 == 1 and p4 == 0.045, skin .. ": every other tone is as it was")
	-- on the page: Rarity Borders' and Icon Border Weight's cards are drawn in the quieter colors
	P:ShowPage("icons"); M.runTimers()
	local good, n4 = true, 0
	for _, pair in ipairs({ { "border", "all" }, { "border", "unc" }, { "borderWeight", "normal" }, { "borderWeight", "bold" } }) do
		for _, px in ipairs(card(P, pair[1], pair[2]).px) do
			local q = px:IsShown() and tonumber(tostring(px.tone):match("^q(%d)$"))
			if q then
				n4 = n4 + 1
				local r, g, b = soft(Q[q])
				if not (near(px.color[1], r) and near(px.color[2], g) and near(px.color[3], b) and px.color[4] == 1) then good = false end
			end
		end
	end
	check(good and n4 == 20 + 12 + 12 + 12, skin .. ": on the page every border piece of the five cards is its quieter color (" .. n4 .. " pieces)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. Crisper round toggles: BagSmith's own discs, at whole screen pixels
------------------------------------------------------------------------
do
	-- the two images: a white disc that fills its image, its rim one texel soft, as tools/generate_discs.py makes it
	local TGA = dofile("tests/tga.lua")
	for _, f in ipairs({ { "ui-disc.tga", 64 }, { "ui-disc-small.tga", 32 } }) do
		local t = TGA.load("BagSmith/Media/" .. f[1])
		local N = f[2]
		check(t and t.w == N and t.h == N and t.type == 10 and t.bpp == 32 and t.desc == 8, f[1] .. ": " .. N .. " square, 32-bit, stored as BagSmith's other images are")
		local function alpha(x, y) return t.pixels:byte((y * N + x) * 4 + 4) end
		local white, exact, softCount, mirrored = true, true, 0, true
		for y = 0, N - 1 do
			for x = 0, N - 1 do
				local at = (y * N + x) * 4
				if t.pixels:byte(at + 1) ~= 255 or t.pixels:byte(at + 2) ~= 255 or t.pixels:byte(at + 3) ~= 255 then white = false end
				-- how much of this texel is inside the circle that touches all four sides: 8 by 8 samples
				local inside = 0
				for sy = 0, 7 do for sx = 0, 7 do
					local dx, dy = x + (sx + 0.5) / 8 - N / 2, y + (sy + 0.5) / 8 - N / 2
					if dx * dx + dy * dy <= (N / 2) * (N / 2) then inside = inside + 1 end
				end end
				local a = alpha(x, y)
				if a ~= math.floor(255 * inside / 64 + 0.5) then exact = false end
				if a > 0 and a < 255 then softCount = softCount + 1 end
				if a ~= alpha(N - 1 - x, y) or a ~= alpha(x, N - 1 - y) or a ~= alpha(y, x) then mirrored = false end
			end
		end
		check(white, f[1] .. ": white all over, so a tint is the whole color and the rim has no dark fringe")
		check(exact, f[1] .. ": each texel as see-through as the part of it outside the circle that touches all four sides")
		check(mirrored, f[1] .. ": the same left to right, top to bottom and corner to corner")
		check(alpha(N / 2, N / 2) == 255 and alpha(0, 0) == 0 and alpha(N - 1, N - 1) == 0 and alpha(N / 2, 0) == 255 and alpha(0, N / 2) == 255 and alpha(N - 1, N / 2 - 1) == 255 and alpha(N / 2 - 1, N - 1) == 255,
			f[1] .. ": solid at its middle and where it touches each side, clear at the corners")
		-- one texel soft: along a diagonal the rim is at most two texels, and the soft texels are a thin ring of the whole
		local diag = 0
		for i = 0, N / 2 - 1 do local a = alpha(i, i); if a > 0 and a < 255 then diag = diag + 1 end end
		check(diag >= 1 and diag <= 2 and softCount < 4 * N, f[1] .. ": its rim is a texel or two wide (" .. diag .. " on the diagonal, " .. softCount .. " soft texels in all)")
	end
	local f = io.open("tools/generate_discs.py", "r")
	local src = f and f:read("*a") or ""
	if f then f:close() end
	check(src:find("'ui-disc.tga': 64", 1, true) and src:find("'ui-disc-small.tga': 32", 1, true) and src:find("SAMPLES = 8", 1, true), "tools/generate_discs.py is what makes them: both names, their sizes, 8 by 8 samples")
end
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, P = boot(skin)
	P:ShowPage("automation"); M.runTimers()
	n:Set("autoOpenMail", false); M.runTimers()
	check(P.PILL_DISC == DISC and P.PILL_DISC_SMALL == DOT, skin .. ": a pill's round pieces are BagSmith's own two discs")
	local own, count = true, 0
	for _, b in ipairs(pills(toggles(P, "Open My Bags At"))) do
		count = count + 1
		if not (b.edge[1].texture == DISC and b.edge[2].texture == DISC and b.fill[1].texture == DISC and b.fill[2].texture == DISC and b.dot.texture == DOT and b.dotHole.texture == DOT
			and b.edge[3].texture == FLAT and b.fill[3].texture == FLAT) then own = false end
		for _, t in ipairs({ b.edge[1], b.edge[2], b.edge[3], b.fill[1], b.fill[2], b.fill[3], b.dot, b.dotHole }) do if t.texture == MASK then own = false end end
	end
	check(own and count == 6, skin .. ": each pill's ends are the larger disc, its dot and the dot's hole the smaller, its bars flat; the game's round mask is on none of them")
	-- the colors are as they were: the look's and the accent's, solid
	local ar, ag, ab = n.Skins:Accent()
	local on, off = pills(toggles(P, "Open My Bags At"))[1], pills(toggles(P, "Open My Bags At"))[2]
	local mr, mg, mb = n.Skins:Color("muted")
	local bgc = n.Skins:Current().bg
	local cardC = skin == "classic" and { bgc[1] * 0.82, bgc[2] * 0.82, bgc[3] * 0.82 } or { bgc[1] + (1 - bgc[1]) * 0.025, bgc[2] + (1 - bgc[2]) * 0.025, bgc[3] + (1 - bgc[3]) * 0.025 }
	check(on.on and near(on.edge[1].color[1], ar) and near(on.edge[1].color[2], ag) and near(on.edge[1].color[3], ab) and on.edge[1].color[4] == 1 and not on.dotHole:IsShown()
		and not off.on and off.dotHole:IsShown() and near(off.edge[1].color[1], cardC[1] + (mr - cardC[1]) * 0.65) and near(off.fill[1].color[1], cardC[1]) and off.fill[1].color[4] == 1,
		skin .. ": the colors are as they were: the accent when on, a quiet edge over the card's color when off, all solid")
	-- Style's Classic drawing keeps the game's round mask for its portrait: only the pills changed
	P:ShowPage("look"); M.runTimers()
	local round = 0
	for _, px in ipairs(card(P, "skin", "classic").px) do if px:IsShown() and px.round then round = round + 1; if px.texture ~= MASK then round = -99 end end end
	check(round == 3, skin .. ": (the Classic drawing's three round pieces are the game's round mask still)")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
-- whole screen pixels, at several scales. px: how many screen pixels a UI unit is.
local function wholePx(v, unit) local k = v / unit; return math.abs(k - math.floor(k + 0.5)) < 1e-6, math.floor(k + 0.5) end
for _, case in ipairs({
	{ name = "1080p at full UI scale", px = 1080 / 768, edge = 1, ring = 3, tall = 42 },
	{ name = "1.6 pixels a unit", px = 1.6, edge = 2, ring = 3, tall = 48 },
	{ name = "1.75 pixels a unit", px = 1.75, edge = 2, ring = 4, tall = 53 },
	{ name = "one pixel a unit", px = 1, edge = 1, ring = 2, tall = 30 },
	{ name = "2160p at full UI scale", px = 2160 / 768, edge = 3, ring = 6, tall = 84 },
	{ name = "half a pixel a unit", px = 0.5, edge = 1, ring = 1, tall = 15 },
	{ name = "0.4 pixels a unit (a small UI in a window at half scale)", px = 0.4, edge = 1, ring = 1, tall = 12 },
}) do
	local n, M, P = boot("modern", nil, { factor = 1 / case.px })
	P:ShowPage("automation"); M.runTimers()
	n:Set("autoOpenMail", false); M.runTimers()
	local r = toggles(P, "Open My Bags At")
	local unit = 1 / case.px
	local S = case.name .. ": "
	local sized, placed, even, hung, widths = true, true, true, true, true
	local eN, rN, hN
	for _, b in ipairs(pills(r)) do
		local e, f = b.edge, b.fill
		local H, E = e[1].w, e[1].w - f[1].w
		-- every size a whole number of pixels
		for _, v in ipairs({ e[1].w, e[1].h, e[2].w, e[2].h, e[3].h, f[1].w, f[1].h, f[2].w, f[2].h, f[3].h, b.dot.w, b.dot.h, b.dotHole.w, b.dotHole.h, b:GetHeight() }) do
			if not wholePx(v, unit) then sized = false end
		end
		if not wholePx(b:GetWidth(), unit) then widths = false end
		-- every inset a whole number of pixels: the fill's from the edge, the dot's from the pill's left
		for _, v in ipairs({ f[1].points[1][4], f[1].points[1][5], f[2].points[1][4], f[2].points[1][5], f[3].points[1][5], f[3].points[2][5], b.dot.points[1][4] }) do
			if not wholePx(v, unit) then placed = false end
		end
		-- the edge the same all round, the ring the same all round
		local _, edgePx = wholePx(E / 2, unit)
		local _, ringPx = wholePx((b.dot.w - b.dotHole.w) / 2, unit)
		local _, tallPx = wholePx(H, unit)
		eN, rN, hN = eN or edgePx, rN or ringPx, hN or tallPx
		if edgePx ~= eN or ringPx ~= rN or tallPx ~= hN then even = false end
		if not (near(e[1].w, e[1].h) and near(e[2].w, H) and near(e[3].h, H) and near(b:GetHeight(), H) and near(f[1].w, f[1].h) and near(f[2].w, f[1].w) and near(f[3].h, f[1].h) and near(b.dot.w, b.dot.h) and near(b.dotHole.w, b.dotHole.h)) then even = false end
		if not (near(f[1].points[1][4], E / 2) and near(f[1].points[1][5], -E / 2) and near(f[2].points[1][4], -E / 2) and near(f[2].points[1][5], -E / 2) and near(f[3].points[1][5], -E / 2) and near(f[3].points[2][5], -E / 2)) then even = false end
		if not wholePx(E / 2, unit) or not wholePx((b.dot.w - b.dotHole.w) / 2, unit) then even = false end
		-- every piece hangs from the pill's top edge with a height of its own: none is stretched between two edges
		if not (e[1].points[1][1] == "TOPLEFT" and e[2].points[1][1] == "TOPRIGHT" and f[1].points[1][1] == "TOPLEFT" and f[2].points[1][1] == "TOPRIGHT" and #e[1].points == 1 and #e[2].points == 1 and #f[1].points == 1 and #f[2].points == 1) then hung = false end
		for _, bar in ipairs({ e[3], f[3] }) do
			if not (#bar.points == 2 and bar.points[1][1] == "TOPLEFT" and bar.points[2][1] == "TOPRIGHT" and bar.points[1][2] == b and bar.points[2][2] == b and bar.points[1][5] == bar.points[2][5]
				and near(bar.points[1][4], H / 2) and near(bar.points[2][4], -H / 2) and bar.h) then hung = false end
		end
		if e[1].points[1][5] ~= 0 or e[2].points[1][5] ~= 0 or e[3].points[1][5] ~= 0 or e[1].points[1][4] ~= 0 or e[2].points[1][4] ~= 0 then hung = false end
		if not (b.dot.points[1][1] == "LEFT" and b.dotHole.points[1][1] == "CENTER" and b.dotHole.points[1][2] == b.dot and b.dotHole.w < b.dot.w) then hung = false end
	end
	check(sized, S .. "every piece of every pill is a whole number of screen pixels wide and tall")
	check(placed, S .. "and every inset is a whole number of pixels")
	check(even, S .. "the edge is the same on every side, the ring the same all round, and the bars as tall as the discs they join")
	check(hung, S .. "each piece hangs from the pill's top edge with a height of its own")
	check(widths, S .. "a pill is a whole number of pixels wide")
	check(eN == case.edge and rN == case.ring and hN == case.tall, S .. "a pill " .. tostring(hN) .. " pixels tall, its edge " .. tostring(eN) .. ", a hollow dot's ring " .. tostring(rN))
	-- the nearest whole pixel: no piece is more than half a pixel from the size it is meant to be
	local b1 = pills(r)[1]
	check(math.abs(b1.edge[1].w - 30) <= unit / 2 + 1e-9 and math.abs(b1.dot.w - 12) <= unit / 2 + 1e-9 and b1.pixels and near(b1.pixels.px, unit), S .. "each size is the nearest whole pixel to what it is meant to be")
	-- the row is laid out as it was: lines 38 apart, pills 8 apart, the next line when the row is full
	local x, line, flow = 0, 0, true
	for _, b in ipairs(pills(r)) do
		if x > 0 and x + b:GetWidth() > r:GetWidth() then x, line = 0, line + 1 end
		if not near(b.points[1][4], x) or b.points[1][5] ~= -(26 + line * 38) then flow = false end
		x = x + b:GetWidth() + 8
	end
	check(flow and line == 1 and #pills(r) == 6, S .. "the row is laid out as it was: pills 8 apart, lines 38 apart")
	check((n.errors or 0) == 0, S .. "no errors")
end
do
	-- his scale, about 1.6 to 1.75: the edge is two crisp pixels, a touch stronger than the pixel and a bit it was
	for _, px in ipairs({ 1.6, 1.65, 1.7, 1.75 }) do
		local n, M, P = boot("modern", nil, { factor = 1 / px })
		P:ShowPage("automation"); M.runTimers()
		local b = pills(toggles(P, "Open My Bags At"))[1]
		local E = (b.edge[1].w - b.fill[1].w) / 2
		check(near(E * px, 2, 1e-6) and E > 1 and E <= 1.25 + 1e-9, "at " .. px .. " pixels a unit the edge is two whole pixels (" .. E .. " units)")
	end
end
do
	-- the scale is read each time the row is laid out: a new UI scale, or a scaled window, is followed
	local factor = 1
	local n, M, P = boot("modern", nil, { factor = 1 })
	_G.PixelUtil.GetPixelToUIUnitFactor = function() return factor end
	P:ShowPage("automation"); M.runTimers()
	local b = pills(toggles(P, "Open My Bags At"))[1]
	check(b.edge[1].w == 30 and b.fill[1].w == 28 and b.dot.w == 12 and b.dotHole.w == 8 and b:GetHeight() == 30 and b.fill[1].points[1][4] == 1, "one pixel a unit: 30, 28, 12 and 8, the edge one unit, as before")
	factor = 1 / 1.75
	P:Refresh(); M.runTimers()
	b = pills(toggles(P, "Open My Bags At"))[1]
	check(near(b.edge[1].w, 53 / 1.75) and near(b.fill[1].w, 49 / 1.75) and near(b.dot.w, 21 / 1.75) and near(b.dotHole.w, 13 / 1.75) and near(b:GetHeight(), 53 / 1.75), "the UI scale changes and the page is drawn again: its pills are 53, 49, 21 and 13 pixels now")
	-- the window's own scale counts: half the scale, twice the units to a pixel
	for _, p2 in ipairs(pills(toggles(P, "Open My Bags At"))) do p2.GetEffectiveScale = function() return 0.5 end end
	P:Refresh(); M.runTimers()
	b = pills(toggles(P, "Open My Bags At"))[1]
	local unit = (1 / 1.75) / 0.5
	check(near(b.pixels.px, unit) and wholePx(b.edge[1].w, unit) and near(b.edge[1].w, 26 * unit) and near((b.edge[1].w - b.fill[1].w) / 2, unit), "a window at half scale: its pills are whole pixels at that scale (26 tall, the edge one)")
	check((n.errors or 0) == 0, "no errors")
end
do
	-- a client without PixelUtil: the screen's height says how big a pixel is; without that either, a unit is a pixel
	local n, M, P = boot("modern", nil, { noPixelUtil = true, screen = 1440 })
	P:ShowPage("automation"); M.runTimers()
	local b = pills(toggles(P, "Open My Bags At"))[1]
	local unit = 768 / 1440
	check(near(b.pixels.px, unit) and near(b.edge[1].w, 56 * unit) and near((b.edge[1].w - b.fill[1].w) / 2, 2 * unit), "without PixelUtil the screen's height is used: 1440 tall, a pill 56 pixels, its edge two")
	check((n.errors or 0) == 0, "no errors")
	n, M, P = boot("modern", nil, { noPixelUtil = true })
	P:ShowPage("automation"); M.runTimers()
	b = pills(toggles(P, "Open My Bags At"))[1]
	check(b.pixels.px == 1 and b.edge[1].w == 30 and b.fill[1].w == 28 and b.dot.w == 12 and b.dotHole.w == 8, "with neither, a unit is taken for a pixel and nothing fails")
	check((n.errors or 0) == 0, "no errors")
	-- a scale the game reports as nothing, or as zero, is taken for one
	n, M, P = boot("modern", nil, { factor = 1 })
	P:ShowPage("automation"); M.runTimers()
	for _, p2 in ipairs(pills(toggles(P, "Open My Bags At"))) do p2.GetEffectiveScale = function() return 0 end end
	P:Refresh(); M.runTimers()
	b = pills(toggles(P, "Open My Bags At"))[1]
	check(b.edge[1].w == 30 and b.fill[1].w == 28 and (n.errors or 0) == 0, "a window whose scale reads as nothing is drawn as at full scale")
	local pp = P.PillPixels(b)
	check(pp.H == 30 and pp.E == 1 and pp.D == 12 and pp.R == 2 and pp.whole(0.2, 1) == 1 and pp.whole(0.2) == 0 and pp.whole(12.4) == 12 and pp.whole(12.5) == 13, "(the sizes it works from: 30, 1, 12 and 2, each to the nearest pixel, an edge never less than one)")
	-- far smaller than any screen shows it: nothing rounds away to nothing, and the hole is never wider than its dot
	local tiny = P.PillPixels({ GetEffectiveScale = function() return 0.1 end })
	check(near(tiny.px, 10) and tiny.H == 30 and tiny.E == 10 and tiny.D == 10 and tiny.R == 10, "at a tenth of a pixel a unit a pill is three pixels tall, and its edge, dot and ring one pixel each: none is nothing")
	local speck = P.PillPixels({ GetEffectiveScale = function() return 0.04 end })
	check(near(speck.px, 25) and near(speck.H, 25) and near(speck.E, 25) and near(speck.D, 25) and near(speck.R, 25), "and smaller still, where even the dot would round away, each is one pixel")
	for _, p2 in ipairs(pills(toggles(P, "Open My Bags At"))) do p2.GetEffectiveScale = function() return 0.1 end end
	P:Refresh(); M.runTimers()
	b = pills(toggles(P, "Open My Bags At"))[1]
	check(b.dot.w == 10 and b.dotHole.w == 10 and b.fill[1].w == 10 and b.edge[1].w == 30 and (n.errors or 0) == 0, "and drawn that small, the dot's hole is one pixel, never a size below nothing")
end
do
	-- the row's other pills, the second row of them, and a reused row are sized the same way
	local n, M, P = boot("modern", nil, { factor = 1 / 1.6 })
	P:ShowPage("automation"); M.runTimers()
	click(M, more(P, "Auto Travel Mode"))
	local all, count = true, 0
	for _, r in ipairs(shown(P, "toggles")) do
		for _, b in ipairs(pills(r)) do
			count = count + 1
			if not (wholePx(b.edge[1].w, 1 / 1.6) and near(b.edge[1].w, 30) and near((b.edge[1].w - b.fill[1].w) / 2, 2 / 1.6) and near(b.dot.w, 19 / 1.6) and near(b.dotHole.w, 13 / 1.6)) then all = false end
		end
	end
	check(all and count == 12, "both rows of pills, Open My Bags At and Step Aside At, are sized alike (48 pixels tall, the edge two, the dot 19 and its hole 13)")
	-- a click still flips its setting, the pointer still lights it, a disabled one still does nothing
	local b = pills(toggles(P, "Open My Bags At"))[1]
	click(M, b)
	check(n.db.autoOpenVendor == false and pills(toggles(P, "Open My Bags At"))[1].on == false and pills(toggles(P, "Open My Bags At"))[1].dotHole:IsShown(), "a click still turns its setting off, and the dot is a ring")
	click(M, pills(toggles(P, "Open My Bags At"))[1])
	check(n.db.autoOpenVendor == true and not pills(toggles(P, "Open My Bags At"))[1].dotHole:IsShown(), "and on again, the dot whole")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. What this beta did not touch
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:ShowPage("general"); M.runTimers()
	-- (by design since 2.0.0-beta8: General is redone: no headed card, how BagSmith opens on a plain card, and its other
	-- three cards folded under the names they had. Until then it was laid out as it had been: three or more headed
	-- cards and no More cards. The redone page is read in core_2_0_0_beta8_system_tests.lua.)
	check(#shown(P, "head") == 0 and mores(P) == "Tooltips = All three on | Blizzard's Interface = Bank window replaced, bag bar shown | Notices = Login message on, What's New on"
		and #shown(P, "toggles") == 0 and #shown(P, "card") == 1 and row(P, "check", "replaceBlizzardBags") ~= nil, "General is redone since beta8: no headed cards, three More cards: " .. mores(P))
	P:ShowPage("look"); M.runTimers()
	-- (by design since 2.0.0-beta10: sheets are called tabs: Style's folded card "Sheet Tabs" is "Tabs")
	-- (by design since 2.0.0-beta15, Shweep: "also move Tabs just under More": Tabs is the first of Style's folded cards; it stood third)
	-- (by design since 2.0.0-beta18, Shweep's notes of 1 Dec: Tabs to the Tabs page, List View Rows to Columns, Full-Width
	-- Recent and Pinned to the sections they act on, Show Empty Slots under Icons View Layout, and "Size and Text" renamed
	-- ("#3 and can use an ampersand"): Style keeps one More card)
	check(mores(P) == "Scale, Text Size & Font = Scale 100%, text 100%, Default Font", "Style is as it was: " .. mores(P))
	P:ShowPage("window"); M.runTimers()
	check(#shown(P, "more") == 6 and row(P, "check", "lockWindows") ~= nil, "so is Windows")   -- (by design since 2.5.0-beta4: six folded cards, Controller among them)
	P:ShowPage("icons"); M.runTimers()
-- (by design since 2.0.0-beta18, Shweep, of the names offered: "all sounds good": Icon Size & Dimming, was Size and Dimming)
	-- (by design since 2.3.0-beta4: Item Icons folds nothing; its More cards became Corners & Marks and Special Bags)
	check(mores(P) == "" and heads(P) == "At a Glance",   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
		"Item Icons' More cards: " .. mores(P))   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards, Icon Size and Junk & Unusable Items)
	P:ShowPage("automation"); M.runTimers()
	check(#pills(toggles(P, "Open My Bags At")) == 6 and row(P, "seg", "closeOnLeave") ~= nil and row(P, "check", "cleanOnOpen").info:IsShown() and row(P, "check", "autoSellJunk").help:IsShown(), "Automations' other rows are as they were")
	-- nothing saved changes: the two settings keep their keys, kinds and defaults
	check(n.db.shardKeep == 0 and n.db.questFrame == true, "Soul Shards to Keep starts at none and the gold frame on, as before")
	local toc = io.open("BagSmith/BagSmith.toc", "r")
	local text = toc:read("*a"); toc:close()
	-- (by design since 2.0.0-beta7: the version moves on; what this set checks is in beta6 and every build after it)
	local beta = tonumber(text:match("## Version: 2%.0%.0%-beta(%d+)\n"))
	-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
	check((beta ~= nil and beta >= 6) or (beta == nil and text:find("## Version: %d+%.%d+%.%d+\n") ~= nil) or (text:find("\n## Version: 2%.0%.[1-9]") or text:find("\n## Version: 2%.[1-9]") or text:find("\n## Version: [3-9]%.")) ~= nil, "the TOC says 2.0.0-beta6 or a later build")
	check((n.errors or 0) == 0, "no errors")
end
