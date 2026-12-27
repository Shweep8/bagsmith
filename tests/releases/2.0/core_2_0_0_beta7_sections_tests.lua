-- ======== 2.0.0-beta7: the Sections pages of Settings, redone ========
-- The Settings redesign reaches the Organize pages. This set is the four under Sections: Sections, Dynamic Sections,
-- Custom Sections and Global Inv Sections, to the pattern Shweep settled with the mockup (as Style, Windows, Item Icons
-- and Automations were redone in beta1 and beta5):
--   the page's name is a title row, every page's now, the pages listed under another included; then one line saying
--   what the page is for; a plain card with what most players set; a quiet More; and each of the other cards the page
--   had as a folded More card of the same name, saying in a line what it holds.
--   Open with Sections, Reagent Bag and Global Inventory's Open with Sections are picture cards (they were written
--   buttons), with seven new drawings. The types Split Consumables and Split Gear split out are round toggles on a row
--   named Split Out (they were a tick box each).
-- Two shared pieces came with them: a round toggle that is not a setting of its own (Panel:Toggles items with value
-- and onSet), and a More card's own heading extras for search results (Panel:More's fifth argument).
-- Nothing saved changes: every setting keeps its key, its name and what it saves; every help text is still there (two
-- say "turn off" where they said "untick"); a search still finds every row; a link to an old heading still lands.
-- Two search fixes came in the same beta (Shweep: "fix those two search oddities in this beta too"), and section 13
-- follows them where they show on these pages: a result that sits under another setting lines up under it, with the
-- page's name and the card's heading at the left edge; and Custom Sections' row of example buttons is a searched row,
-- found by a button's name and no longer drawn with whatever else its page has in the results.
-- The mock draws nothing: what is tested is what each piece is told. How it looks in the game is Shweep's to see.
-- (by design since 2.0.0-beta8) Three things this set pinned changed on purpose in beta8, and each check that read them
-- follows the new way, as strictly, with a note where it changed:
--   how an item finds its section is a callout at the foot of Sections and of Custom Sections (pools note, notebox and
--   steps), always showing, its order a row of steps and one line under them. It was a folded More card on each page:
--   Which Section an Item Goes To on Sections, and How an Item Finds Its Section on Custom Sections;
--   Highlight Pinned Sections is a picture row in a folded card of its own on Sections, Pinned Sections, just above
--   Move, Pin and Hide Sections. It was a tick box at the end of that card;
--   "usual section" is "default section" in every help text.

-- o.sets: the game client has equipment sets; o.items(M): more items in the bags
local function boot(skin, profile, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	-- textures that keep a height or a width set alone (the mock's forget it): a picture card's edge has one
	local tex0 = M.tex
	M.tex = function() local t = tex0(); t.SetHeight = function(self, h) self.h = h end; t.SetWidth = function(self, w) self.w = w end; return t end
	if o.sets then M.installEquipmentSets() else M.removeEquipmentSets() end
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	if o.items then o.items(M) end
	local p = { skin = skin or "modern" }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "1.12.1" }
	_G.BagSmithWhatsNew = nil
	local n = M.loadAddon("BagSmith")
	n.version = "2.0.0-beta7"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	return n, M, P
end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function mores(P) local t = {}; for _, w in ipairs(shown(P, "more")) do t[#t + 1] = w.title .. " = " .. tostring(w.summary) end; return table.concat(t, " | ") end
local function openOnes(P) local t = {}; for _, w in ipairs(shown(P, "more")) do if w.open then t[#t + 1] = w.title end end; return table.concat(t, "|") end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function tick(M, c, on) c.box:SetChecked(on); click(M, c.box) end
-- a row of round toggles by its name (the first, or the one under a More card), its pills, and one pill by its key
local function toggles(P, label) for _, w in ipairs(P.pools.toggles or {}) do if w:IsShown() and w.label == label then return w end end end
local function pills(r) local t = {}; for _, b in ipairs(r and r.pills or {}) do if b:IsShown() then t[#t + 1] = b end end; return t end
local function pill(P, key) for _, w in ipairs(shown(P, "toggles")) do for _, b in ipairs(pills(w)) do if b.key == key then return b end end end end
-- a row's pills as words: each name, a star when it is on, a tilde when it is disabled
local function said(r)
	local t = {}
	for _, b in ipairs(pills(r)) do t[#t + 1] = tostring(b.label.text) .. (b.on and "*" or "") .. (b.disabled and "~" or "") end
	return table.concat(t, "|")
end
local function card(P, key, value) local r = row(P, "pick", key); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local function cardNames(r)
	local names = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	return table.concat(names, "|")
end
local function options(r)
	local t = {}
	for _, c in ipairs(r and r.btns or {}) do if c:IsShown() then t[#t + 1] = tostring(c.value) .. "=" .. c.label.text end end
	return table.concat(t, ",")
end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function keysShown(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	for _, w in ipairs(shown(P, "toggles")) do for _, b in ipairs(pills(w)) do t[b.key] = "pill" end end
	return t
end
local function keyList(P)
	local t = {}
	for k in pairs(keysShown(P)) do t[#t + 1] = k end
	table.sort(t)
	return table.concat(t, ",")
end
local function texts(P) local t = {}; for _, w in ipairs(shown(P, "text")) do t[#t + 1] = w.text.text end; return t end
local function hasText(P, words) for _, w in ipairs(shown(P, "text")) do if w.text.text == words then return w end end end
local function button(P, label) for _, b in ipairs(shown(P, "btn")) do if b.label.text == label then return b end end end
local function heads(P) local t = {}; for _, h in ipairs(shown(P, "head")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function head(P, name) for _, h in ipairs(shown(P, "head")) do if h.text.text == name then return h end end end
local function titles(P) local t = {}; for _, h in ipairs(shown(P, "ptitle")) do t[#t + 1] = h.text.text end; return table.concat(t, "|") end
local function title(P, name) for _, h in ipairs(shown(P, "ptitle")) do if h.text.text == name then return h end end end
-- where a row sits on the page: how far down, and how far in from the left
local function top(w) return -(w.points[1][5]) end
local function left(w) return w.points[1][4] end
-- the heading a row is listed under (search results): the last one above it
local function under(P, w)
	local best
	for _, h in ipairs(shown(P, "head")) do if w and top(h) < top(w) and (not best or top(h) > top(best)) then best = h end end
	return best and best.text.text or nil
end
local function openAll(P, M) P.moreOpen = setmetatable({}, { __index = function() return true end }); P:Refresh(); M.runTimers() end
local function same(c, r, g, b, a) return c and math.abs(c[1] - r) < 1e-9 and math.abs(c[2] - g) < 1e-9 and math.abs(c[3] - b) < 1e-9 and (a == nil or math.abs(c[4] - a) < 1e-9) end
-- the plain card (the first on the page), and the card that hangs from an open More card's line
local function plain(P) return shown(P, "card")[1] end
local function hung(P, m) for _, c in ipairs(shown(P, "card")) do if m and top(c) == top(m) + P.MORE_H - 1 then return c end end end
-- what sits on a card, top to bottom (and left to right on a line): each row as its kind and its key, a button or a
-- row of round toggles by its name
local NOT_ROWS = { card = true, sep = true, notebox = true }   -- (since 2.0.0-beta8: a callout's box is no row either)
local function rowsOn(P, c)
	if not c then return "(no card)" end
	local t = {}
	local lo, hi = top(c), top(c) + c:GetHeight()
	for pool, list in pairs(P.pools) do
		if not NOT_ROWS[pool] then
			for _, w in ipairs(list) do
				if w:IsShown() and w.points[1] and top(w) >= lo and top(w) < hi then
					local name = pool
					if w.key then name = pool .. ":" .. tostring(w.key)
					elseif pool == "btn" then name = "btn:" .. tostring(w.label.text)
					elseif pool == "toggles" then name = "toggles:" .. tostring(w.label) end
					t[#t + 1] = { top(w), left(w), name }
				end
			end
		end
	end
	table.sort(t, function(a, b) if a[1] ~= b[1] then return a[1] < b[1] end if a[2] ~= b[2] then return a[2] < b[2] end return a[3] < b[3] end)
	local names = {}
	for i, r in ipairs(t) do names[i] = r[3] end
	return table.concat(names, " > ")
end
-- the list of sections on Move, Pin and Hide Sections (the one with Recent Items in it: a search can show other pages'
-- lists too): its rows by section, their order, the list itself; and a row's box in a column
local function listRows(P)
	for _, l in ipairs(shown(P, "list")) do
		local out, order = {}, {}
		for _, r in ipairs(l.rows) do if r:IsShown() then out[r.id] = r; order[#order + 1] = r.id end end
		if out["~recent"] then return out, order, l end
	end
	return {}, {}, nil
end
local function box(r, key) local b = r and r.cols and r.cols[key]; return b and b:IsShown() and b or nil end
-- (since 2.0.0-beta8) a callout by its title, its box (the one that starts at the title's top), and what its row of
-- steps says, one after the other with " > " between (every row of steps showing, a "/" between two rows)
local function note(P, title) for _, w in ipairs(P.pools.note or {}) do if w:IsShown() and w.title == title then return w end end end
local function noteBox(P, w) for _, b in ipairs(shown(P, "notebox")) do if w and top(b) == top(w) then return b end end end
local function stepsSaid(P)
	local out = {}
	for _, w in ipairs(shown(P, "steps")) do
		local t = {}
		for _, c in ipairs(w.chips) do if c:IsShown() then t[#t + 1] = tostring(c.label.text) end end
		out[#out + 1] = table.concat(t, " > ")
	end
	return table.concat(out, " / ")
end
-- a page's title row: its name, its icon in the accent at full strength, and that it is the only title
local function titled(n, P, page, name)
	local t = shown(P, "pagetitle")
	local ar, ag, ab = n.Skins:Accent()
	return #t == 1 and t[1].page == page and t[1].text.text == name and t[1].icon.texture == P.PAGE_ICON[page] and P.PAGE_ICON[page] ~= nil and same(t[1].icon.color, ar, ag, ab, 1)
		and #shown(P, "head") == 0 and #shown(P, "ptitle") == 0 and top(t[1]) == 4
end

local SKINS = { "modern", "classic" }
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences. Where that happens to a text or a
-- help line this set reads from a widget, the constant holds a line break where the space between two sentences was,
-- as the widget now does, with a note on it; the words are the same. This one is the first.)
local OPENING = "Group your items into sections.\nClick a header to collapse it, and drag headers to reorder them."
local VALUES_HELP = "Each section's header shows what its items are worth: V for vendor, and AH when you have a price addon like Auctionator. In 'Compact View' the header shows a coin |TInterface\\MoneyFrame\\UI-GoldIcon:0|t instead: hover or click it for the values. Turn it off for cleaner headers. You can still hover a section's name to see the values."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #1; since 2.7.2-beta2, Shweep's "help text is good": the coin is 'Compact View's)
-- (by design since 2.0.0-beta8: the callout's line, on Sections and on Custom Sections, and what it adds while Recent
-- Items is on; and the order above it as steps. Sections' own sentence, in the folded card Which Section an Item Goes
-- To, was "An item goes to the first of these that fits: its gear set, Junk if you marked it, Favorites if starred,
-- the section you moved it to, one of your sections whose rules it fits, or its usual section.")
local FINDS = "How an Item Finds Its Section"
local FINDS_TEXT = "An item goes to the first one that fits, so it's only ever in one section."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #7)
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences: the callout's second sentence
-- starts a line of its own, so this begins with a line break where it began with a space)
local FINDS_RECENT = "\nRecent Items is the one exception: it lists what you just picked up as well."
local WHICH_TEXT = FINDS_TEXT .. FINDS_RECENT
-- (by design since 2.0.0-beta10: the callout's steps: the last is "Default section"; it was "Its default section")
local STEPS = "Junk > Favorites > Moved by hand > Your sections > Default section"
-- (by design since 2.0.0-beta18, Shweep: "when we say things like \"By Section\" at end of a sentence it's hard to know it
-- is speaking of a function": these lines name the Sections switch; and All is Combined ("wonder if All was ever the
-- best name?"). Keys in Their Own Section's name lost "(All and By Bag)", which its line says now.)
local KEYS_HELP = "Applies when Sections is set to Combined or By Bag.\nBy Section always gives keys their own section."   -- (its two sentences on two lines: the beta11 rule)   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #2)
-- (by design since 2.0.0-beta10: Reagent Bag Slot: its help says "this slot's items"; it said "reagent-bag items")
local REAGENT_HELP = "When Sections is set to By Section, this slot's items are sorted by type.\nBy Bag shows each bag as a section."
-- (the two help texts that changed a word in this beta: "Untick a type" and "a kind you untick" before)
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences: a line break where the space
-- between this help's two sentences was)
local CONS_HELP = "Splits Consumables into Food, Drink, Potions and more.\nTurn a type off to keep it in Consumables."
local GEAR_HELP = "Splits Gear into Gear: Soulbound and Gear: BoE. Gear that binds when used, or doesn't bind, stays in Gear: Other, and so does a kind you turn off."
local FOOD_HELP = "Includes items that are both food and drink."
local SOULBOUND_HELP = "Bind on pickup, and bind on equip once it's bound to you."
local BOE_HELP = "Bind on equip, not yet bound: you can still trade it or sell it on the AH."
local ORDER_TEXTS = {
	-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences, sentences sharing a line while
	-- they fit: the first two of these four each have a line break where the space after the first sentence was; the
	-- other two are shown as they were)
	"Your sections show in this order, dynamic and custom ones included.\nUse the arrows to move one.",
	"Pin shows a section ahead of your other sections, just under Recent.\nYou can also pin one by right-clicking its title.\nPins don't apply when Sections is set to By Bag.",   -- (by design since 2.0.0-beta18, as noted above KEYS_HELP)
	"All Items is the list you see when Sections is set to Combined. There, a pinned or dynamic section shows above it or below it by its place in this list.",   -- (by design since 2.0.0-beta18)
	"Uncheck Vendor or AH to hide a section while you're at a vendor or the auction house. It comes back when you leave. Hiding doesn't stop Blizzard's Sell All Junk button from selling them.",   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #8)
}
-- (by design since 2.0.0-beta11: Highlight Pinned Sections' help has a second sentence, how to pin a section; and, a
-- line past its width breaking between its sentences, the row shows it on a line of its own)
local HIGHLIGHT_HELP = "A light background in your accent color behind each pinned section.\nPin a section by right-clicking it and selecting Pin Section."
-- (by design since 2.0.0-beta8: still five, but Which Section an Item Goes To, the first, is gone, the others are each
-- one place up, and Pinned Sections is new, the fourth. They were "Which Section an Item Goes To", "Keys & Reagent
-- Bag", "Consumables", "Gear", "Move, Pin and Hide Sections", and the first one's line "The first one that fits".)
-- (by design since 2.0.0-beta10: the order of More on Sections, and Reagent Bag Slot. The two cards about order and
-- pins lead, Move, Pin and Hide Sections first, and the three about what gets a section of its own follow; and Keys &
-- Reagent Bag is Keys & Reagent Bag Slot, its line saying "reagent bag slot". They were "Keys & Reagent Bag",
-- "Consumables", "Gear", "Pinned Sections", "Move, Pin and Hide Sections". TITLES is in the page's order, so where a
-- check names a card by its place in TITLES the number follows: Move, Pin and Hide Sections is 1 (was 5), Pinned
-- Sections 2 (was 4), Keys & Reagent Bag Slot 3 (was 1), Consumables 4 (was 2), Gear 5 (was 3). Where TITLES[1] stands
-- for the first card on the page and TITLES[5] for the last, the number stays and the card is the one now there.)
local TITLES = { "Move, Pin and Hide Sections", "Pinned Sections", "Keys & Reagent Bag Slot", "Consumables", "Gear" }
local FRESH = "Move, Pin and Hide Sections = None pinned or hidden | Pinned Sections = Not highlighted | Keys & Reagent Bag Slot = Keys on their own, reagent bag slot on its own | Consumables = Not split | Gear = Not split"
local CONS = { { "Food", "Food" }, { "Drink", "Drink" }, { "Potion", "Potions" }, { "Elixir", "Elixirs" }, { "Flask", "Flasks" }, { "Scroll", "Scrolls" }, { "Bandage", "Bandages" }, { "Enhance", "Item Enhancements" }, { "Other", "Consumables: Other" } }
local GEAR = { { "Soulbound", "Gear: Soulbound", SOULBOUND_HELP }, { "BoE", "Gear: BoE", BOE_HELP } }

------------------------------------------------------------------------
-- 1. Sections: its title, its line, the plain card, and five folded cards (and, since 2.0.0-beta8, the callout)
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	P:ShowPage("sections"); M.runTimers()
	check(titled(n, P, "sections", "Sections"), skin .. ": Sections has its name as a title row, its icon in the accent, and no headed card")
	local lines = shown(P, "text")
	-- (by design since 2.0.0-beta8: the page has a second text, the line of the callout at its foot, which always shows;
	-- folded, the page had the opening line alone)
	check(#lines == 2 and lines[1].text.text == OPENING and left(lines[1]) == 0 and top(lines[1]) > top(shown(P, "pagetitle")[1]) and lines[2].text.text == WHICH_TEXT and top(lines[2]) > top(more(P, TITLES[5])),
		skin .. ": it opens with one line saying what the page is for, under its title: " .. tostring(lines[1] and lines[1].text.text))
	-- the plain card: Open with Sections as picture cards, and two switches
	local c = plain(P)
	check(#shown(P, "card") == 1 and c and top(c) > top(lines[1]) and left(c) == 0 and c:GetWidth() == 513 and rowsOn(P, c) == "pick:grp > check:allCombined > check:allNoExtraSections > check:remember > check:sectionValues",
		skin .. ": one plain card under the line, holding Open with Sections, All Tab Shows Combined, Hide Extra Sections on All, Remember Which Sections Are Collapsed and Show Section Values, in that order: " .. rowsOn(P, c))
	check(keyList(P) == "allCombined,allNoExtraSections,grp,remember,sectionValues" and #shown(P, "pick") == 1 and #shown(P, "check") == 4 and #shown(P, "seg") == 0, skin .. ": and no other setting is on the page while its cards are folded: " .. keyList(P))
	local g, rem, val = row(P, "pick", "grp"), row(P, "check", "remember"), row(P, "check", "sectionValues")
	-- (by design since 2.0.0-beta18: the first picture is Combined; it was None)
	-- (by design since 2.1.0-beta1, Shweep's pick A on a player's report: in Settings it says it is for your bags, the bank keeping its own)
	check(g.text.text == "Open with Sections" and cardNames(g) == "Combined|By Section*|By Bag" and g.help:IsShown() and (g.help.text:gsub("\n", " ")) == P.ROWS.grp.settingsHelp and left(g) == 10, skin .. ": Open with Sections is three picture cards, the one in use marked: " .. cardNames(g))
	check(rem.text.text == "Remember Which Sections Are Collapsed" and not rem.help:IsShown() and not (rem.info and rem.info:IsShown()) and rem.box:GetChecked() == true and left(rem) == 10,
		skin .. ": Remember Which Sections Are Collapsed, on as it starts, with no help as before")
	check(val.text.text == "Show Section Values" and val.info and val.info:IsShown() and val.info.title == "Show Section Values" and #val.info.lines == 1 and val.info.lines[1] == VALUES_HELP
		and not val.help:IsShown() and val.box:GetChecked() == true and left(val) == 10, skin .. ": Show Section Values, its help behind an (i), not a line under it")
	check(val.info.points[1][1] == "LEFT" and val.info.points[1][2] == val.text and val.info.points[1][4] == #"Show Section Values" * 6 + 6, skin .. ": the (i) sits right after the row's name")
	-- (by design since issue #35: All Tab Shows Combined, under Open with Sections, adds a row and its hairline to the card)
	-- (by design: Hide Extra Sections on All, under All Tab Shows Combined, adds a row and its hairline to the card)
	-- (by design since 2.0.0-beta8: the page has a third hairline, between the two rows of the callout at its foot; the
	-- card's own two are counted by where they are. The page had two in all.)
	local inCard = 0
	for _, s in ipairs(shown(P, "sep")) do if top(s) > top(c) and top(s) < top(c) + c:GetHeight() then inCard = inCard + 1 end end
	check(top(c) + c:GetHeight() >= top(val) + val:GetHeight() and inCard == 4 and #shown(P, "sep") == 5, skin .. ": the five rows are inside the card, a hairline between one and the next")
	tick(M, rem, false)
	check(n.db.remember == false and row(P, "check", "remember").box:GetChecked() == false, skin .. ": unticking Remember turns it off")
	tick(M, row(P, "check", "sectionValues"), false)
	check(n.db.sectionValues == false and n.db.remember == false, skin .. ": unticking Show Section Values turns it off")
	n:Set("remember", true); n:Set("sectionValues", true); M.runTimers()
	-- a quiet More, then the five cards the page had, folded
	local cap = shown(P, "caption")
	check(#cap == 1 and cap[1].label == "More" and cap[1].text.text == "More" and top(cap[1]) >= top(c) + c:GetHeight() and top(cap[1]) < top(more(P, TITLES[1])), skin .. ": a quiet More between the plain card and the folded ones")
	-- (by design since 2.0.0-beta10: the order of More on Sections: FRESH is in the new order, so the message says so)
	check(mores(P) == FRESH, skin .. ": five More cards, in the order they have since beta10, each saying what it holds on a fresh profile: " .. mores(P))
	local closed, down = true, true
	for i, t in ipairs(TITLES) do
		local m = more(P, t)
		if not m or m.open or m.key ~= "sections/" .. t or m.text.text ~= t or m.sum.text ~= m.summary or m:GetHeight() ~= 30 or left(m) ~= 0 then closed = false end
		if m and not m.arrow.texture:find("ui%-chev%-right%.tga$") then closed = false end
		if m and i > 1 and top(m) ~= top(more(P, TITLES[i - 1])) + 36 then down = false end
	end
	check(closed and down and #shown(P, "more") == 5 and openOnes(P) == "", skin .. ": all five closed, one under the other, each a single line with its name and its line")
	check(#shown(P, "toggles") == 0 and #shown(P, "list") == 0 and #shown(P, "listhead") == 0 and #shown(P, "step") == 0, skin .. ": closed, none of their rows is on the page")
	-- (since 2.0.0-beta8, in place of the folded card Which Section an Item Goes To, which was the first of the five)
	-- the callout at the foot of the page: how an item finds its section, always showing
	local nt = note(P, FINDS)
	local nb = noteBox(P, nt)
	check(#shown(P, "note") == 1 and nt and nt.text.text == FINDS and nt:GetHeight() == 30 and left(nt) == 0 and top(nt) == top(more(P, TITLES[5])) + 36 and nt:GetScript("OnClick") == nil,
		skin .. ": under the folded cards, a callout named How an Item Finds Its Section, which is no button: it cannot be folded")
	check(#shown(P, "notebox") == 1 and nb and left(nb) == 0 and nb:GetWidth() == 513 and rowsOn(P, nb) == "note > steps > text", skin .. ": its box starts at its title and holds a row of steps, then one line: " .. rowsOn(P, nb))
	local st = shown(P, "steps")[1]
	check(stepsSaid(P) == STEPS and left(st) == 13 and top(st) > top(nt) and top(lines[2]) > top(st) and left(lines[2]) == 13 and top(nb) + nb:GetHeight() >= top(lines[2]) + lines[2]:GetHeight(),
		skin .. ": the order an item is looked at as steps, then that it goes to the first one that fits, both inside the box, 13 in: " .. stepsSaid(P))
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 2. Sections: what each folded card's line says, in every state
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local S = n.Sections
	P:ShowPage("sections"); M.runTimers()
	local function line(t) return tostring(more(P, t) and more(P, t).summary) end
	-- Keys & Reagent Bag: the keys, then the reagent bag
	-- (by design since 2.0.0-beta10: Reagent Bag Slot: the card is "Keys & Reagent Bag Slot" and its line says "reagent
	-- bag slot on its own" or "reagent bag slot mixed in", in each of the four checks below; they said "Keys & Reagent
	-- Bag" and "reagent bag")
	n:Set("keys", false); M.runTimers()
	check(line("Keys & Reagent Bag Slot") == "Keys mixed in, reagent bag slot on its own", skin .. ": keys off: " .. line("Keys & Reagent Bag Slot"))
	n:Set("reagent", "inline"); M.runTimers()
	check(line("Keys & Reagent Bag Slot") == "Keys mixed in, reagent bag slot mixed in", skin .. ": and the reagent bag slot mixed in: " .. line("Keys & Reagent Bag Slot"))
	n:Set("keys", true); M.runTimers()
	check(line("Keys & Reagent Bag Slot") == "Keys on their own, reagent bag slot mixed in", skin .. ": keys on again: " .. line("Keys & Reagent Bag Slot"))
	n:Set("reagent", "lane"); M.runTimers()
	check(line("Keys & Reagent Bag Slot") == "Keys on their own, reagent bag slot on its own", skin .. ": and the reagent bag slot on its own: " .. line("Keys & Reagent Bag Slot"))
	-- (by design since 2.0.0-beta8: Which Section an Item Goes To is no folded card any more, so it has no line to read:
	-- the check that its line always said "The first one that fits" is, in its place, the line of the card this beta
	-- added, Pinned Sections, in its two states)
	local pinnedSaid = { line("Pinned Sections") }
	n:Set("pinnedHighlight", true); M.runTimers()
	pinnedSaid[2] = line("Pinned Sections")
	n:Set("pinnedHighlight", false); M.runTimers()
	pinnedSaid[3] = line("Pinned Sections")
	check(table.concat(pinnedSaid, " / ") == "Not highlighted / Highlighted / Not highlighted" and more(P, "Which Section an Item Goes To") == nil, skin .. ": Pinned Sections says whether pinned sections are highlighted: " .. table.concat(pinnedSaid, " / "))

	-- Consumables: how many types are split out, through the pills
	click(M, more(P, "Consumables"))
	tick(M, row(P, "check", "splitCons"), true)
	check(n.db.splitCons == true and line("Consumables") == "Split into 9 types" and more(P, "Consumables").open, skin .. ": Split Consumables ticked: " .. line("Consumables"))
	local said9 = {}
	for i, k in ipairs(CONS) do
		click(M, pill(P, "splitConsTypes:" .. k[1]))
		said9[i] = line("Consumables")
	end
	check(table.concat(said9, " / ") == "Split into 8 types / Split into 7 types / Split into 6 types / Split into 5 types / Split into 4 types / Split into 3 types / Split into 2 types / Split into 1 type / Not split",
		skin .. ": and as each type's pill is turned off: " .. table.concat(said9, " / "))
	check(n.db.splitCons == true and toggles(P, "Split Out") ~= nil and #pills(toggles(P, "Split Out")) == 9, skin .. ": (with none left the switch is still on, and its pills still there)")
	click(M, pill(P, "splitConsTypes:Flask"))
	check(line("Consumables") == "Split into 1 type", skin .. ": one pill on again: " .. line("Consumables"))
	click(M, pill(P, "splitConsTypes:Food"))
	check(line("Consumables") == "Split into 2 types", skin .. ": and another: " .. line("Consumables"))
	n:Set("splitCons", false); M.runTimers()
	check(line("Consumables") == "Not split", skin .. ": the switch off, whatever the types say: " .. line("Consumables"))
	n:Set("splitConsTypes", {}); n:Set("splitCons", true); M.runTimers()
	check(line("Consumables") == "Split into 9 types", skin .. ": on with nothing turned off: all nine")
	n:Set("splitCons", false); M.runTimers()

	-- Gear: split by binding or not
	click(M, more(P, "Gear"))
	tick(M, row(P, "check", "splitGear"), true)
	check(n.db.splitGear == true and line("Gear") == "Split by binding", skin .. ": Split Gear ticked: " .. line("Gear"))
	click(M, pill(P, "splitGearTypes:BoE"))
	check(line("Gear") == "Split by binding", skin .. ": one kind turned off, the other still splits: " .. line("Gear"))
	click(M, pill(P, "splitGearTypes:Soulbound"))
	check(line("Gear") == "Not split" and n.db.splitGear == true, skin .. ": both kinds off: " .. line("Gear"))
	click(M, pill(P, "splitGearTypes:BoE"))
	check(line("Gear") == "Split by binding", skin .. ": one on again: " .. line("Gear"))
	n:Set("splitGear", false); M.runTimers()
	check(line("Gear") == "Not split", skin .. ": the switch off: " .. line("Gear"))
	n:Set("splitGearTypes", {}); M.runTimers()
	click(M, more(P, "Gear"))

	-- Move, Pin and Hide Sections: how many are pinned, how many are hidden at a vendor or the auction house
	local ORDER = "Move, Pin and Hide Sections"
	S:SetPinned("TradeGoods", true); M.runTimers()
	check(line(ORDER) == "1 pinned", skin .. ": one section pinned: " .. line(ORDER))
	S:SetPinned("Gear", true); M.runTimers()
	check(line(ORDER) == "2 pinned", skin .. ": two: " .. line(ORDER))
	S:SetShown("Junk", "vendor", false); P:Refresh(); M.runTimers()
	check(line(ORDER) == "2 pinned, 1 hidden at a vendor or the AH", skin .. ": and one hidden at vendors: " .. line(ORDER))
	S:SetShown("Junk", "ah", false); P:Refresh(); M.runTimers()
	check(line(ORDER) == "2 pinned, 1 hidden at a vendor or the AH", skin .. ": hidden at both, it is still one section: " .. line(ORDER))
	S:SetShown("~fav", "ah", false); P:Refresh(); M.runTimers()
	check(line(ORDER) == "2 pinned, 2 hidden at a vendor or the AH", skin .. ": Favorites hidden at the auction house: " .. line(ORDER))
	S:SetPinned("TradeGoods", false); S:SetPinned("Gear", false); M.runTimers()
	check(line(ORDER) == "2 hidden at a vendor or the AH", skin .. ": nothing pinned: " .. line(ORDER))
	S:SetShown("Junk", "vendor", true); S:SetShown("Junk", "ah", true); P:Refresh(); M.runTimers()
	check(line(ORDER) == "1 hidden at a vendor or the AH", skin .. ": Junk shown again: " .. line(ORDER))
	S:SetShown("~fav", "ah", true); P:Refresh(); M.runTimers()
	check(line(ORDER) == "None pinned or hidden", skin .. ": and Favorites: " .. line(ORDER))
	-- it counts what the list shows: a section with no box there is not counted
	n.db.sectionHide["~recent"] = { vendor = true }; P:Refresh(); M.runTimers()
	check(line(ORDER) == "None pinned or hidden", skin .. ": Recent Items has no Vendor box, so it is not counted as hidden")
	n.db.sectionHide["~recent"] = nil
	n.db.pinnedSections.GearSoulbound = true; P:Refresh(); M.runTimers()
	check(line(ORDER) == "None pinned or hidden", skin .. ": a split section's pin does not count while the split is off: it is not in the list")
	n:Set("splitGear", true); M.runTimers()
	check(line(ORDER) == "1 pinned", skin .. ": and counts once the split is on: " .. line(ORDER))
	n:Set("splitGear", false); M.runTimers()
	n.db.pinnedSections.GearSoulbound = nil
	local mine = S:Create("Professions"); M.runTimers()
	S:SetPinned(mine, true); M.runTimers()
	check(line(ORDER) == "1 pinned", skin .. ": a section of your own, pinned: " .. line(ORDER))
	S:SetShown(mine, "vendor", false); P:Refresh(); M.runTimers()
	check(line(ORDER) == "1 pinned, 1 hidden at a vendor or the AH", skin .. ": and hidden at vendors: " .. line(ORDER))
	S:SetPinned(mine, false); S:SetShown(mine, "vendor", true); P:Refresh(); M.runTimers()
	-- Junk left out of the order still has its row, and counts
	table.remove(n.db.laneOrder, n.IndexOf(n.db.laneOrder, "Junk"))
	S:SetPinned("Junk", true); M.runTimers()
	check(line(ORDER) == "1 pinned", skin .. ": Junk outside the order still counts: " .. line(ORDER))
	S:SetPinned("Junk", false); table.insert(n.db.laneOrder, "Junk"); M.runTimers()
	-- through the list's own boxes, the line follows while the card stays open
	click(M, more(P, ORDER))
	local rows = listRows(P)
	box(rows.Consumables, "pin"):SetChecked(true); click(M, box(rows.Consumables, "pin"))
	check(S:Pinned("Consumables") and line(ORDER) == "1 pinned" and more(P, ORDER).open, skin .. ": the list's Pin box pins a section, and the card's line follows: " .. line(ORDER))
	rows = listRows(P)
	box(rows.Gear, "vendor"):SetChecked(false); click(M, box(rows.Gear, "vendor"))
	check(not S:Shown("Gear", "vendor") and line(ORDER) == "1 pinned, 1 hidden at a vendor or the AH" and more(P, ORDER).open, skin .. ": its Vendor box hides one: " .. line(ORDER))
	rows = listRows(P)
	box(rows.Quest, "ah"):SetChecked(false); click(M, box(rows.Quest, "ah"))
	check(not S:Shown("Quest", "ah") and line(ORDER) == "1 pinned, 2 hidden at a vendor or the AH", skin .. ": its AH box another: " .. line(ORDER))
	check(more(P, ORDER).sum.text == line(ORDER) and mores(P):find("Move, Pin and Hide Sections = 1 pinned, 2 hidden at a vendor or the AH", 1, true) ~= nil, skin .. ": the line is what the card shows")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 3. Sections: opening each card, one at a time
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	P:ShowPage("sections"); M.runTimers()
	-- (by design since 2.0.0-beta8: this began by opening Which Section an Item Goes To, the first folded card, and its
	-- three checks read the one text it held. That card is gone: what it said is the callout at the foot of the page,
	-- which shows without being opened. So the same three checks are of the callout: what it holds, its sentence word
	-- for word inside its box, and that what is under an open card moves down, the callout with it.)
	local nt = note(P, FINDS)
	local nb = noteBox(P, nt)
	check(openOnes(P) == "" and nt and nb and nt.icon.texture:find("ui%-info%.tga$") and #shown(P, "card") == 1 and #shown(P, "notebox") == 1 and rowsOn(P, nb) == "note > steps > text" and keyList(P) == "allCombined,allNoExtraSections,grp,remember,sectionValues",
		skin .. ": How an Item Finds Its Section shows with every card folded: a row of steps and one text, in a box of its own: " .. rowsOn(P, nb))
	local t = hasText(P, WHICH_TEXT)
	check(t and top(t) > top(shown(P, "steps")[1]) and top(shown(P, "steps")[1]) == top(nt) + 26 and left(t) == 13 and #shown(P, "text") == 2 and stepsSaid(P) == STEPS, skin .. ": its sentence, word for word, inside the box, under the steps")
	local at = top(nt)

	-- Keys & Reagent Bag: the switch, then the picture cards
	-- (by design since 2.0.0-beta8: Keys & Reagent Bag is the first of TITLES, Consumables the second and Gear the third,
	-- each one place up from where it was; Move, Pin and Hide Sections is still the fifth. Every TITLES[i] from here
	-- to the end of this section follows.)
	-- (by design since 2.0.0-beta10: the order of More on Sections: Keys & Reagent Bag Slot is the third of TITLES,
	-- Consumables the fourth and Gear the fifth; Pinned Sections is the second and Move, Pin and Hide Sections the first.
	-- Every TITLES[i] from here to the end of this section follows once more. The card after Keys & Reagent Bag Slot is
	-- still Consumables, TITLES[4]; the last card on the page, which the callout stands under, is TITLES[5], now Gear.)
	click(M, more(P, TITLES[3]))
	local m = more(P, TITLES[3])
	check(m.arrow.texture:find("ui%-chev%-down%.tga$") and #shown(P, "card") == 2 and top(more(P, TITLES[4])) > top(row(P, "pick", "reagent")) and top(more(P, TITLES[4])) == top(hung(P, m)) + hung(P, m):GetHeight() + 8
		and top(note(P, FINDS)) == top(more(P, TITLES[5])) + 36 and top(note(P, FINDS)) == at + hung(P, m):GetHeight() + 1 and top(noteBox(P, note(P, FINDS))) == top(note(P, FINDS)), skin .. ": opened, a card hangs from its line, and the next card's line and the callout move down under it")
	-- (by design since 2.0.0-beta8: two texts stay on the page, its opening line and the callout's; it was one, with the
	-- first card's text folded away)
	-- (by design since 2.0.0-beta10: the order of More on Sections, and Reagent Bag Slot: the card is TITLES[3], named Keys & Reagent Bag Slot)
	check(openOnes(P) == TITLES[3] and rowsOn(P, hung(P, m)) == "check:keys > pick:reagent" and keyList(P) == "allCombined,allNoExtraSections,grp,keys,reagent,remember,sectionValues" and #shown(P, "text") == 2,
		skin .. ": Keys & Reagent Bag Slot opens to its two rows, on a card hanging from its line: " .. rowsOn(P, hung(P, m)) .. " / " .. openOnes(P))
	local ky, rb = row(P, "check", "keys"), row(P, "pick", "reagent")
	check(ky.text.text == "Keys in Their Own Section" and ky.help:IsShown() and ky.help.text == KEYS_HELP and ky.box:GetChecked() == true and left(ky) == 10 and top(ky) == top(m) + 36,
		skin .. ": Keys in Their Own Section, with its help, on as it starts")
	-- (by design since 2.0.0-beta10: Reagent Bag Slot: the row is "Reagent Bag Slot (Sections: All)", it was "Reagent Bag
	-- (Sections: All)"; and in the two checks after it the card is TITLES[3] and its line says "reagent bag slot")
	check(rb.text.text == "Reagent Bag Slot (Sections: Combined)" and cardNames(rb) == "Mixed In|Own Section*" and rb.help:IsShown() and rb.help.text == REAGENT_HELP and left(rb) == 10 and row(P, "seg", "reagent") == nil,
		skin .. ": Reagent Bag Slot is two picture cards with its help: " .. cardNames(rb))
	tick(M, ky, false)
	check(n.db.keys == false and more(P, TITLES[3]).open and more(P, TITLES[3]).summary == "Keys mixed in, reagent bag slot on its own", skin .. ": unticking Keys turns it off, the card's line follows, and it stays open")
	click(M, card(P, "reagent", "inline"))
	check(n.db.reagent == "inline" and more(P, TITLES[3]).open and more(P, TITLES[3]).summary == "Keys mixed in, reagent bag slot mixed in" and cardNames(row(P, "pick", "reagent")) == "Mixed In*|Own Section",
		skin .. ": pressing Mixed In sets the reagent bag slot, and the line follows")

	-- Consumables: the switch; its pills come with it
	-- (by design since 2.0.0-beta10: the order of More on Sections: Consumables is TITLES[4] in the four lines that name it; it was TITLES[2])
	click(M, more(P, TITLES[4]))
	m = more(P, TITLES[4])
	check(openOnes(P) == TITLES[4] and rowsOn(P, hung(P, m)) == "check:splitCons" and keyList(P) == "allCombined,allNoExtraSections,grp,remember,sectionValues,splitCons", skin .. ": Consumables opens to its switch alone while it is off: " .. rowsOn(P, hung(P, m)))
	local sc = row(P, "check", "splitCons")
	check(sc.text.text == "Split Consumables by Type" and sc.help:IsShown() and sc.help.text == CONS_HELP and sc.box:GetChecked() == false and left(sc) == 10 and top(sc) == top(m) + 36, skin .. ": Split Consumables by Type, with its help, off as it starts")
	tick(M, sc, true)
	m = more(P, TITLES[4])
	local so = toggles(P, "Split Out")
	check(n.db.splitCons == true and m.open and rowsOn(P, hung(P, m)) == "check:splitCons > toggles:Split Out" and so and left(so) == 28 and so:GetWidth() == 475 and top(so) > top(row(P, "check", "splitCons")),
		skin .. ": ticked, a row of round toggles named Split Out comes under it, indented: " .. rowsOn(P, hung(P, m)))
	check(#shown(P, "toggles") == 1 and #shown(P, "check") == 5, skin .. ": one row of pills, not a line for each type")

	-- Gear: the same
	-- (by design since 2.0.0-beta10: the order of More on Sections: Gear is TITLES[5] in the four lines that name it; it was TITLES[3])
	click(M, more(P, TITLES[5]))
	m = more(P, TITLES[5])
	check(openOnes(P) == TITLES[5] and rowsOn(P, hung(P, m)) == "check:splitGear" and keyList(P) == "allCombined,allNoExtraSections,grp,remember,sectionValues,splitGear" and #shown(P, "toggles") == 0, skin .. ": Gear opens to its switch, and Consumables folds with its pills: " .. rowsOn(P, hung(P, m)))
	local sg = row(P, "check", "splitGear")
	check(sg.text.text == "Split Gear by Binding" and sg.help:IsShown() and sg.help.text == GEAR_HELP and sg.box:GetChecked() == false and left(sg) == 10, skin .. ": Split Gear by Binding, with its help, off as it starts")
	tick(M, sg, true)
	m = more(P, TITLES[5])
	so = toggles(P, "Split Out")
	check(n.db.splitGear == true and m.open and rowsOn(P, hung(P, m)) == "check:splitGear > toggles:Split Out" and so and left(so) == 28 and said(so) == "Gear: Soulbound*|Gear: BoE*",
		skin .. ": ticked, its two kinds come as pills under it, indented: " .. said(so))

	-- Move, Pin and Hide Sections: its four texts, the column headings, the list, the highlight and its opacity
	-- (by design since 2.0.0-beta8: the highlight and its opacity are no longer in this card. The card ends with the
	-- list, and holds no setting of its own; it ended "... > listhead > list > check:pinnedHighlight" and the page then
	-- had pinnedHighlight among its settings. The three checks of the highlight follow this card's, further down, in
	-- the folded card it moved to, Pinned Sections.)
	-- (by design since 2.0.0-beta10: the order of More on Sections: Move, Pin and Hide Sections is TITLES[1] in the four
	-- lines that name it, down to the list's arrows; it was TITLES[5])
	click(M, more(P, TITLES[1]))
	m = more(P, TITLES[1])
	check(openOnes(P) == TITLES[1] and rowsOn(P, hung(P, m)) == "text > text > text > text > listhead > list" and keyList(P) == "allCombined,allNoExtraSections,grp,remember,sectionValues",
		skin .. ": Move, Pin and Hide Sections opens to its texts and the list under its headings: " .. rowsOn(P, hung(P, m)))
	local got = texts(P)
	-- (by design since 2.0.0-beta8: a sixth text follows them on the page, the callout's line; there were five)
	check(#got == 6 and got[2] == ORDER_TEXTS[1] and got[3] == ORDER_TEXTS[2] and got[4] == ORDER_TEXTS[3] and got[5] == ORDER_TEXTS[4] and got[6] == WHICH_TEXT, skin .. ": the four texts it had, in order, word for word, and the callout's line after them")
	local lh = shown(P, "listhead")[1]
	local labels = {}
	for _, l in ipairs(lh.labels) do if l:IsShown() then labels[#labels + 1] = l.text end end
	local rows, order = listRows(P)
	-- (by design since 2.5.0-beta22: Library Books, one more row)
	check(table.concat(labels, "|") == "Pin|Vendor|AH" and #order == #n.db.laneOrder and #order == 27 and table.concat(order, ",") == table.concat(n.db.laneOrder, ",") and left(shown(P, "list")[1]) == 10 and shown(P, "list")[1]:GetWidth() == 493,
		skin .. ": Pin, Vendor and AH over one list of the sections in their order, the split ones among them while they split: " .. #order .. " rows")
	check(box(rows.Gear, "pin") and box(rows.Gear, "vendor") and box(rows.Gear, "ah") and rows["~recent"] and not box(rows["~recent"], "pin") and not box(rows["~recent"], "vendor"), skin .. ": a section's row has its three boxes, Recent Items none, as before")
	-- the list works from inside the card: the arrows move a section
	rows = listRows(P)
	at = n.IndexOf(n.db.laneOrder, "Consumables")
	click(M, rows.Consumables.down)
	check(n.IndexOf(n.db.laneOrder, "Consumables") == at + 1 and more(P, TITLES[1]).open, skin .. ": the list's arrows still move a section, the card still open")

	-- (by design since 2.0.0-beta8: Highlight Pinned Sections is in a folded card of its own, Pinned Sections, the fourth,
	-- as a picture row of two cards, Highlighted and Off, where it was a tick box at the end of Move, Pin and Hide
	-- Sections. Its three checks, as they were but for that: its name and help and no opacity while it is off; on,
	-- Highlight Opacity under it, indented; a step up sets it.)
	-- (by design since 2.0.0-beta10: the order of More on Sections: Pinned Sections is the second card, TITLES[2], in the
	-- lines that name it from here to where the highlight is pressed on again; it was the fourth, TITLES[4])
	click(M, more(P, TITLES[2]))
	m = more(P, TITLES[2])
	local hl = row(P, "pick", "pinnedHighlight")
	-- (by design since 2.0.0-beta18, Shweep: "Should full width pinned go into Sections > Pinned Sections?" Yes: Full-Width
	-- Pinned is the card's last row, under the highlight and its opacity, and the card's line says it while it applies)
	local pinLine = function(hl) return (hl and "Highlighted" or "Not highlighted") .. (P.IconLayout() == "full" and "" or (n.db.splitViewPinnedWide and ", full width" or ", sharing rows")) end
	check(openOnes(P) == TITLES[2] and rowsOn(P, hung(P, m)) == "pick:pinnedHighlight > check:showEmptyPinned > check:splitViewPinnedWide" and keyList(P) == "allCombined,allNoExtraSections,grp,pinnedHighlight,remember,sectionValues,showEmptyPinned,splitViewPinnedWide" and row(P, "check", "pinnedHighlight") == nil and #shown(P, "list") == 0   -- (by design since 2.3.0-beta1: Show Empty Pinned Sections joins the Pinned Sections card, before Full-Width Pinned)
		and hl.text.text == "Highlight Pinned Sections" and hl.help:IsShown() and hl.help.text == HIGHLIGHT_HELP and left(hl) == 10 and top(hl) == top(m) + 36 and cardNames(hl) == "Highlighted|Off*" and options(hl) == "true=Highlighted,false=Off" and #shown(P, "step") == 0,
		skin .. ": Highlight Pinned Sections, with its help, and no opacity while it is off")
	click(M, card(P, "pinnedHighlight", true))
	m = more(P, TITLES[2])
	local st = row(P, "step", "pinnedHighlightAlpha")
	check(n.db.pinnedHighlight == true and m.open and m.summary == pinLine(true) and cardNames(row(P, "pick", "pinnedHighlight")) == "Highlighted*|Off" and rowsOn(P, hung(P, m)) == "pick:pinnedHighlight > step:pinnedHighlightAlpha > check:showEmptyPinned > check:splitViewPinnedWide"   -- (by design since 2.3.0-beta1: Show Empty Pinned Sections joins the Pinned Sections card, before Full-Width Pinned)
		and st and st.text.text == "Highlight Opacity" and left(st) == 28 and st.value.text == "15", skin .. ": Highlighted pressed, Highlight Opacity comes under it, indented: " .. rowsOn(P, hung(P, m)))
	click(M, st.plus)
	check(math.abs(n.db.pinnedHighlightAlpha - 0.20) < 1e-9 and row(P, "step", "pinnedHighlightAlpha").value.text == "20" and more(P, TITLES[2]).open, skin .. ": a step up sets it, the card still open")
	click(M, card(P, "pinnedHighlight", false))
	check(n.db.pinnedHighlight == false and more(P, TITLES[2]).open and more(P, TITLES[2]).summary == pinLine(false) and row(P, "step", "pinnedHighlightAlpha") == nil and math.abs(n.db.pinnedHighlightAlpha - 0.20) < 1e-9,
		skin .. ": pressing Off turns the highlight off: its opacity goes from the card and stays saved")
	click(M, card(P, "pinnedHighlight", true))
	click(M, more(P, TITLES[1]))   -- (by design since 2.0.0-beta10: the order of More on Sections: Move, Pin and Hide Sections is TITLES[1]; it was TITLES[5])

	-- one open at a time; left as it was when the page is opened again; pressed again, it folds
	check(#shown(P, "card") == 2, skin .. ": one card open at a time: the plain card and one more")
	P:ShowPage("look"); M.runTimers()
	check(#shown(P, "list") == 0, skin .. ": (on another page)")
	P:ShowPage("sections"); M.runTimers()
	-- (by design since 2.0.0-beta8: the open card is known by its list's rows and its last text; it was known by
	-- Highlight Opacity, which has left this card. And, folded, the page keeps two texts, its opening line and the
	-- callout's; it kept one.)
	-- (by design since 2.0.0-beta10: the order of More on Sections: the card left open, Move, Pin and Hide Sections, is
	-- TITLES[1] here and in the click after it; it was TITLES[5])
	check(openOnes(P) == TITLES[1] and #shown(P, "list") == 1 and box(listRows(P).Gear, "pin") ~= nil and hasText(P, ORDER_TEXTS[4]) ~= nil and row(P, "step", "pinnedHighlightAlpha") == nil, skin .. ": coming back to the page, the card left open is still the open one")
	click(M, more(P, TITLES[1]))
	check(openOnes(P) == "" and keyList(P) == "allCombined,allNoExtraSections,grp,remember,sectionValues" and #shown(P, "card") == 1 and #shown(P, "list") == 0 and #shown(P, "text") == 2 and note(P, FINDS) ~= nil, skin .. ": pressed again, it folds: " .. keyList(P))
	-- a card open on another page is left alone: the fold is each page's own
	-- (by design since 2.0.0-beta18: Style's one card is Scale, Text Size & Font; List View Rows went to Settings > Columns)
	P:ShowPage("look"); M.runTimers()
	click(M, more(P, "Scale, Text Size & Font"))
	P:ShowPage("sections"); M.runTimers()
	-- (by design since 2.0.0-beta10: the order of More on Sections: the card opened here is the one it was, Keys & Reagent
	-- Bag Slot, TITLES[3] here and in the check that it is still open; it was TITLES[1])
	click(M, more(P, TITLES[3]))
	P:ShowPage("look"); M.runTimers()
	check(more(P, "Scale, Text Size & Font").open, skin .. ": opening a card here leaves Style's open card alone")
	P:ShowPage("sections"); M.runTimers()
	check(openOnes(P) == TITLES[3], skin .. ": and Style's leaves this page's")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 4. The picture rows: Open with Sections, Reagent Bag, and Global Inventory's Open with Sections
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local pics = P.PICTURES
	-- the written buttons a picture row was: Panel:Seg still draws them, and a press of one saves what it always saved
	local function written(key, label, opts, value)
		P:Seg(key, label, opts)
		local s = row(P, "seg", key)
		for _, b in ipairs(s and s.btns or {}) do if b:IsShown() and b.value == value then click(M, b); return true end end
	end
	P:ShowPage("sections"); M.runTimers()
	local g = row(P, "pick", "grp")
	-- (by design since 2.0.0-beta18, Shweep, of names for All: "Combined": the choice is Combined in Settings, on Sections and
	-- on Global Inv Sections; it was None on one and All on the other)
	check(g and row(P, "seg", "grp") == nil and options(g) == "none=Combined,type=By Section,bag=By Bag" and g.btns == g.cards, skin .. ": Open with Sections keeps its three options and their names, as picture cards that answer as its written buttons did: " .. options(g))
	local c1, c2, c3 = g.cards[1], g.cards[2], g.cards[3]
	check(c1:GetWidth() == 132 and c1:GetHeight() == 86 and left(c1) == 0 and left(c2) == 140 and left(c3) == 280 and c1.points[1][5] == -26 and c2.points[1][5] == -26 and c1.canvas:GetWidth() == 120 and c1.canvas:GetHeight() == 56,
		skin .. ": the cards sit side by side under the row's name, each 132 wide with a 120 by 56 drawing")
	local drawn = {}
	for _, v in ipairs({ "none", "type", "bag" }) do
		local c = card(P, "grp", v)
		drawn[#drawn + 1] = c.drawn
		if c.drawn ~= #pics.grp[v]() then drawn[#drawn + 1] = "wrong" end
	end
	check(table.concat(drawn, ",") == "44,35,35", skin .. ": each card has its drawing, piece for piece: " .. table.concat(drawn, ","))
	-- the one in use wears the accent, two thick; the others a quiet line
	local on, off = card(P, "grp", "type"), card(P, "grp", "none")
	local ar, ag, ab = n.Skins:Accent()
	local lr, lg, lb = n.Skins:Color("line")
	check(on.active and same(on.edge[1].color, ar, ag, ab, 1) and on.edge[1].h == 2 and not off.active and same(off.edge[1].color, lr, lg, lb, 0.7) and off.edge[1].h == 1
		and on.label.textColor[1] == n.Skins:Color("heading") and off.label.textColor[1] == n.Skins:Color("muted"), skin .. ": the one in use has the accent around it, two thick, and its name in the heading color")
	-- a click saves what the written button saved
	for _, v in ipairs({ "none", "bag", "type" }) do
		local other = v == "type" and "none" or "type"
		n:Set("grp", other); M.runTimers()
		local wrote = written("grp", "Open with Sections", { { "none", "Combined" }, { "type", "By Section" }, { "bag", "By Bag" } }, v) and n.db.grp
		n:Set("grp", other); M.runTimers()
		click(M, card(P, "grp", v))
		check(wrote == v and n.db.grp == v and card(P, "grp", v).active and not card(P, "grp", other).active, skin .. ": pressing the " .. v .. " card saves " .. v .. ", as its written button did, and the accent moves to it")
	end
	check(n.db.reagent == "lane" and n.db.keys == true, skin .. ": and nothing else")

	-- Reagent Bag
	click(M, more(P, "Keys & Reagent Bag Slot"))   -- (by design since 2.0.0-beta10: Reagent Bag Slot: the card "Keys & Reagent Bag" is "Keys & Reagent Bag Slot")
	local r = row(P, "pick", "reagent")
	check(options(r) == "inline=Mixed In,lane=Own Section" and r.btns == r.cards and r.cards[1]:GetWidth() == 132 and left(r.cards[2]) == 140 and r.cards[1].canvas:GetWidth() == 120,
		skin .. ": Reagent Bag Slot keeps its two options and their names: " .. options(r))   -- (by design since 2.0.0-beta10: Reagent Bag Slot: the message names the row as it is now)
	check(card(P, "reagent", "inline").drawn == #pics.reagent.inline() and card(P, "reagent", "lane").drawn == #pics.reagent.lane() and card(P, "reagent", "inline").drawn == 28 and card(P, "reagent", "lane").drawn == 29,
		skin .. ": each with its drawing: " .. tostring(card(P, "reagent", "inline").drawn) .. ", " .. tostring(card(P, "reagent", "lane").drawn))
	for _, v in ipairs({ "inline", "lane" }) do
		local other = v == "lane" and "inline" or "lane"
		n:Set("reagent", other); M.runTimers()
		local wrote = written("reagent", "Reagent Bag (Sections: All)", { { "inline", "Mixed In" }, { "lane", "Own Section" } }, v) and n.db.reagent
		n:Set("reagent", other); M.runTimers()
		click(M, card(P, "reagent", v))
		-- (by design since 2.0.0-beta10: Reagent Bag Slot: the card that stays open is named "Keys & Reagent Bag Slot")
		check(wrote == v and n.db.reagent == v and card(P, "reagent", v).active and not card(P, "reagent", other).active and more(P, "Keys & Reagent Bag Slot").open, skin .. ": pressing the " .. v .. " card saves " .. v .. ", as its written button did")
	end
	check(n.db.grp == "type", skin .. ": and Open with Sections is as it was")

	-- Global Inventory's own: saved outside every profile, as it was
	P:ShowPage("globalsections"); M.runTimers()
	local G = n.Inventory:Settings()
	local gg = row(P, "pick", "__globalGrp")
	check(gg and row(P, "seg", "__globalGrp") == nil and gg.text.text == "Open with Sections" and options(gg) == "none=Combined,type=By Section" and cardNames(gg) == "Combined|By Section*" and gg.btns == gg.cards and not gg.help:IsShown(),
		skin .. ": Global Inv Sections' Open with Sections is two picture cards, All and By Section, the one Global Inventory uses marked: " .. cardNames(gg))
	check(G.grp == "type" and card(P, "__globalGrp", "none").drawn == #pics.grp.none() and card(P, "__globalGrp", "type").drawn == #pics.grp.type() and card(P, "__globalGrp", "none").drawn == 44,
		skin .. ": each with its drawing, the ones Open with Sections has for the same two")
	local fired = 0
	n:OnSignal("SETTINGS_CHANGED", function(key) if key == "globalInv" then fired = fired + 1 end end)
	for _, v in ipairs({ "none", "type" }) do
		local other = v == "type" and "none" or "type"
		G.grp = other; P:Refresh(); M.runTimers()
		local wrote = written("__globalGrp", "Open with Sections", { { "none", "Combined" }, { "type", "By Section" } }, v) and G.grp
		G.grp = other; P:Refresh(); M.runTimers()
		fired = 0
		click(M, card(P, "__globalGrp", v))
		check(wrote == v and G.grp == v and BagSmithDB.globalInv.grp == v and fired == 1 and card(P, "__globalGrp", v).active and not card(P, "__globalGrp", other).active,
			skin .. ": pressing the " .. v .. " card saves " .. v .. " as Global Inventory's own, as its written button did, and says so once")
	end
	check(n.db.grp == "type" and n.db.__globalGrp == nil and BagSmithDB.profiles.Default.__globalGrp == nil, skin .. ": your profile's Open with Sections is untouched, and nothing is saved in the profile under the row's key")
	click(M, card(P, "__globalGrp", "none"))
	P:ShowPage("sections"); M.runTimers()
	check(cardNames(row(P, "pick", "grp")) == "Combined|By Section*|By Bag", skin .. ": and Sections' own row shows your profile's, not Global Inventory's")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- Global Inventory's choice starts from the profile's the first time, By Bag as By Section, and shows what it holds
	local n, M, P = boot("modern", { grp = "none" })
	P:ShowPage("globalsections"); M.runTimers()
	check(cardNames(row(P, "pick", "__globalGrp")) == "Combined*|By Section" and n.Inventory:Settings().grp == "none", "a profile that opens with no sections: Global Inventory starts on All")
	n, M, P = boot("modern", { grp = "bag" })
	P:ShowPage("globalsections"); M.runTimers()
	check(cardNames(row(P, "pick", "__globalGrp")) == "Combined|By Section*" and n.Inventory:Settings().grp == "type" and card(P, "__globalGrp", "bag") == nil, "a profile that opens By Bag: By Section, and there is no By Bag card")
	check(n:Set("__globalGrp", "bag") == false and n.Inventory:Settings().grp == "type", "By Bag is refused for Global Inventory, as before")
	P:ShowPage("sections"); M.runTimers()
	check(cardNames(row(P, "pick", "grp")) == "Combined|By Section|By Bag*", "(and Sections' own row marks By Bag)")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 5. The seven drawings
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local pics = P.PICTURES
	local MINE = { grp = { "none", "type", "bag" }, __globalGrp = { "none", "type" }, reagent = { "inline", "lane" } }
	local KNOWN = { panel = true, edge = true, bar = true, block = true, accent = true }
	local function by(spec, tone) local t = {}; for _, r in ipairs(spec) do if r[5] == tone then t[#t + 1] = r end end; return t end
	local function count(spec) local t = {}; for _, r in ipairs(spec) do t[r[5]] = (t[r[5]] or 0) + 1 end; return t end
	local function overlap(a, b) return a[1] < b[1] + b[3] and b[1] < a[1] + a[3] and a[2] < b[2] + b[4] and b[2] < a[2] + a[4] end
	-- the y of each line of pieces of a tone and a size, top to bottom, with how many are on it: "13x11,23x6"
	local function lines(spec, tone, w, h)
		local at, ys = {}, {}
		for _, r in ipairs(by(spec, tone)) do if r[3] == w and r[4] == h then if not at[r[2]] then ys[#ys + 1] = r[2] end; at[r[2]] = (at[r[2]] or 0) + 1 end end
		table.sort(ys)
		local t = {}
		for i, y in ipairs(ys) do t[i] = y .. "x" .. at[y] end
		return table.concat(t, ",")
	end
	local all = 0
	for _, set in pairs(pics) do for _ in pairs(set) do all = all + 1 end end
	-- (by design since 2.0.0-beta8: two more, Highlight Pinned Sections' two; there were 38)
	-- (by design since 2.0.0-beta16: forty-one with Tab Type's third, No Tabs; it was forty)
	-- (by design since 2.0.0-beta26: forty-two with Tab Type's fourth, Icons and Names; it was forty-one)
	-- (by design since 2.0.0-beta28: two more, Collapsible Tabs' Off and On: 44)
	-- (by design since 2.0.0-beta31: two more, Hide Tabs in Travel Mode's Off and On: 46)
	check(all == 60 and pics.pinnedHighlight and pics.pinnedHighlight[true] and pics.pinnedHighlight[false], "seven more drawings, and twenty more since: 60 in all (" .. all .. ")")   -- (by design since 2.5.0-beta28: Wrap Around at the Edges' two and Wrap Around To's two, for Quick Setup's Gamepad Setup)   -- (by design since 2.3.0-beta1: forty-nine with Dim Junk Look's three, Sepia, Grayscale and Black and White; it was forty-six)   -- (by design since 2.3.0-beta2: Dim Junk as four cards: Dim Junk's Off, Sepia, Grayscale and Black and White in place of Dim Junk Look's three)   -- (by design since 2.3.0-beta2: Auto Width and Auto Height: fifty-four with their four, Off and On each)   -- (by design since 2.3.0-beta4: fifty-six with Unusable Items' two, Red Overlay and Off)
	local inside, whole, drawn, toned, framed, apart, room = true, true, 0, true, true, true, true
	for key, values in pairs(MINE) do
		for _, v in ipairs(values) do
			local spec = pics[key] and pics[key][v] and pics[key][v]()
			drawn = drawn + 1
			if not (spec and #spec >= 20) then whole = false end
			spec = spec or {}
			-- a window: its panel first, and a frame of four lines around it
			local w = spec[1]
			if not (w and w[1] == 2 and w[2] == 2 and w[3] == 116 and w[4] == 52 and w[5] == "panel" and count(spec).panel == 1 and count(spec).edge == 4) then framed = false end
			for i, r in ipairs(spec) do
				if r[1] < 0 or r[2] < 0 or r[1] + r[3] > 120 or r[2] + r[4] > 56 or r[3] <= 0 or r[4] <= 0 then inside = false end
				local cr, cg, cb, ca = P.ToneColor(r[5])
				if not (KNOWN[r[5]] and cr and cg and cb and ca and ca > 0 and ca <= 1) then toned = false end
				if r[6] or r[7] then toned = false end   -- (square, and all on one level: nothing in these overlaps)
				if r[5] ~= "panel" and r[5] ~= "edge" then
					-- what is in the window is inside its frame, and no two pieces of it touch
					if r[1] < 3 or r[2] < 3 or r[1] + r[3] > 117 or r[2] + r[4] > 53 then room = false end
					for j = i + 1, #spec do if spec[j][5] ~= "panel" and spec[j][5] ~= "edge" and overlap(r, spec[j]) then apart = false end end
				end
			end
		end
	end
	check(drawn == 7 and whole, "seven drawings, none empty")
	check(inside, "each made of rectangles inside its 120 by 56 field")
	check(toned, "each piece square, flat and in a tone the drawings know: the panel, its edge, a bar, a block or the accent")
	check(framed, "each a window: its panel and a frame around it")
	check(room and apart, "what is in a window sits inside its frame, and no two pieces of it overlap")

	-- Open with Sections. None: the items all together, no heading anywhere
	local none, sect, bag = pics.grp.none(), pics.grp.type(), pics.grp.bag()
	local cn, cs, cb = count(none), count(sect), count(bag)
	check(#none == 44 and cn.block == 39 and not cn.bar and not cn.accent and lines(none, "block", 7, 7) == "8x11,18x11,28x11,38x6", "None: thirty-nine items in rows one under the other, the last row part full, and no heading: " .. lines(none, "block", 7, 7))
	-- By Section: three headings, each over a row of its items
	check(#sect == 35 and cs.bar == 3 and cs.block == 27 and not cs.accent and lines(sect, "bar", 26, 3) == "7x1,23x1,39x1" and lines(sect, "block", 7, 7) == "13x11,29x7,45x9",
		"By Section: three headings, each over a row of its items, eleven, seven and nine: " .. lines(sect, "block", 7, 7))
	local over = true
	for _, b in ipairs(by(sect, "bar")) do
		if b[1] ~= 8 then over = false end
		local first
		for _, it in ipairs(by(sect, "block")) do if it[2] == b[2] + 6 and it[1] == 8 then first = it end end
		if not first then over = false end
	end
	check(over, "each heading starts at the window's left, its items right under it from the same place")
	-- By Bag: the same, with a bag's mark before each heading
	check(#bag == 35 and cb.bar == 3 and cb.block == 24 and cb.accent == 3 and lines(bag, "bar", 26, 3) == "7x1,23x1,39x1" and lines(bag, "block", 7, 7) == "13x11,29x8,45x5" and lines(bag, "accent", 5, 5) == "6x1,22x1,38x1",
		"By Bag: three headings over their items, eleven, eight and five, and three marks in the accent: " .. lines(bag, "block", 7, 7))
	local marked = true
	for _, b in ipairs(by(bag, "bar")) do
		local mark
		for _, a in ipairs(by(bag, "accent")) do if a[1] == 8 and a[1] + a[3] < b[1] and a[2] + a[4] / 2 == b[2] + b[4] / 2 then mark = a end end
		if not (mark and b[1] == 16) then marked = false end
	end
	check(marked, "By Bag has a bag's mark before each heading, level with it, and the heading starts after the mark")
	check(by(sect, "bar")[1][1] == 8 and #by(sect, "accent") == 0, "By Section has no such mark: its headings start at the left")
	-- Global Inventory's two are Open with Sections' own
	check(pics.__globalGrp.none == pics.grp.none and pics.__globalGrp.type == pics.grp.type and pics.__globalGrp.bag == nil, "Global Inventory's All and By Section are the same two drawings, and it has no By Bag")

	-- Reagent Bag. Mixed In: its items, in the accent, among the others under one heading
	local mixed, own = pics.reagent.inline(), pics.reagent.lane()
	local cm, co = count(mixed), count(own)
	check(#mixed == 28 and cm.bar == 1 and cm.block == 17 and cm.accent == 5 and lines(mixed, "bar", 26, 3) == "7x1", "Mixed In: one heading, seventeen items and five reagent items in the accent")
	local among, rowsWith = true, {}
	for _, a in ipairs(by(mixed, "accent")) do
		if a[3] ~= 7 or a[4] ~= 7 then among = false end
		rowsWith[a[2]] = true
		local beside = false
		for _, b in ipairs(by(mixed, "block")) do if b[2] == a[2] and (b[1] == a[1] - 10 or b[1] == a[1] + 10) then beside = true end end
		if not beside then among = false end
	end
	check(among and rowsWith[13] and rowsWith[23] and lines(mixed, "block", 7, 7) == "13x8,23x9", "the reagent items sit among the others, in both rows, each the size of an item: " .. lines(mixed, "block", 7, 7) .. " others")
	-- Own Section: the others first, then a heading and the reagent items by themselves
	check(#own == 29 and co.bar == 1 and co.block == 17 and co.accent == 6 and lines(own, "block", 7, 7) == "13x11,23x6" and lines(own, "accent", 26, 3) == "37x1" and lines(own, "accent", 7, 7) == "43x5",
		"Own Section: the seventeen others under their heading, then a heading in the accent over five reagent items in a row of their own")
	local below = true
	for _, a in ipairs(by(own, "accent")) do for _, b in ipairs(by(own, "block")) do if a[2] < b[2] + b[4] then below = false end end end
	check(below and by(own, "bar")[1][2] == 7, "its reagent items are all below the others: a section of their own")
	check(#lines(mixed, "accent", 26, 3) == 0, "Mixed In has no second heading")
	local function items(spec, tone) local c = 0; for _, r in ipairs(by(spec, tone)) do if r[3] == 7 and r[4] == 7 then c = c + 1 end end; return c end
	check(items(mixed, "accent") == 5 and items(own, "accent") == 5 and items(mixed, "block") == items(own, "block"), "the same number of reagent items in both drawings, and of the others")

	-- the tones these use are as they were
	local tr, tg, tb = n.Skins:Color("text")
	local ar, ag, ab = n.Skins:Accent()
	local lr, lg, lb = n.Skins:Color("line")
	check(same({ P.ToneColor("block") }, tr, tg, tb, 0.24) and same({ P.ToneColor("bar") }, tr, tg, tb, 0.38) and same({ P.ToneColor("accent") }, ar, ag, ab, 0.9)
		and same({ P.ToneColor("panel") }, 1, 1, 1, 0.045) and same({ P.ToneColor("edge") }, lr, lg, lb, 0.9), "an item is the text color, faint; a heading stronger; the reagent items and the bag marks the accent")
	check((n.errors or 0) == 0, "no errors")
end
for _, skin in ipairs(SKINS) do
	-- on the page: each card's pieces are where, as big and the color its drawing says
	local n, M, P = boot(skin)
	local pics = P.PICTURES
	P:ShowPage("look"); M.runTimers()   -- (Style first: its Classic card has more pieces, round ones and levels of its own)
	P:ShowPage("sections"); M.runTimers()
	click(M, more(P, "Keys & Reagent Bag Slot"))   -- (by design since 2.0.0-beta10: Reagent Bag Slot: the card "Keys & Reagent Bag" is "Keys & Reagent Bag Slot")
	local function faithful(key, value, spec)
		local c = card(P, key, value)
		local live = 0
		for i, px in ipairs(c.px) do
			if px:IsShown() then
				live = live + 1
				local r = spec[i]
				if not r then return false end
				local cr, cg, cb, ca = P.ToneColor(r[5])
				if px.tone ~= r[5] or px:GetWidth() ~= r[3] or px:GetHeight() ~= r[4] or px.points[1][4] ~= r[1] or px.points[1][5] ~= -r[2] or px.points[1][2] ~= c.canvas then return false end
				if not same(px.color, cr, cg, cb, ca) or px.texture ~= "Interface\\Buttons\\WHITE8X8" or px.round or (px.sublayer or 0) ~= 0 then return false end
			end
		end
		return live == #spec and c.drawn == live
	end
	check(faithful("grp", "none", pics.grp.none()) and faithful("grp", "type", pics.grp.type()) and faithful("grp", "bag", pics.grp.bag()), skin .. ": Open with Sections' three cards draw their drawings one to one, square and flat, in the tones' colors")
	check(faithful("reagent", "inline", pics.reagent.inline()) and faithful("reagent", "lane", pics.reagent.lane()), skin .. ": so do Reagent Bag Slot's two")   -- (by design since 2.0.0-beta10: Reagent Bag Slot: the message names the row as it is now)
	local ar, ag, ab = n.Skins:Accent()
	local marks = 0
	for _, px in ipairs(card(P, "grp", "bag").px) do if px:IsShown() and px.tone == "accent" and same(px.color, ar, ag, ab, 0.9) then marks = marks + 1 end end
	check(marks == 3, skin .. ": By Bag's three bag marks are in your accent color")
	n:Set("accent", "33cc66"); M.runTimers()
	local nr, ng, nb = n.Skins:Accent()
	marks = 0
	for _, px in ipairs(card(P, "reagent", "lane").px) do if px:IsShown() and px.tone == "accent" and same(px.color, nr, ng, nb, 0.9) then marks = marks + 1 end end
	check(marks == 6 and math.abs(nr - 0.2) < 1e-6, skin .. ": a new accent color: Own Section's reagent items and their heading take it")
	P:ShowPage("globalsections"); M.runTimers()
	check(faithful("__globalGrp", "none", pics.grp.none()) and faithful("__globalGrp", "type", pics.grp.type()), skin .. ": and Global Inventory's two cards draw Open with Sections' None and By Section")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 6. The split types: a round toggle each
------------------------------------------------------------------------
local function splitItems(M)
	M.put(0, 2, { id = 118, name = "Minor Healing Potion", q = 1, count = 3, class = 0, subclass = 1, price = 5 })
	M.put(0, 3, { id = 1251, name = "Linen Bandage", q = 1, count = 2, class = 0, subclass = 7, price = 4 })
	M.put(0, 4, { id = 5001, name = "Bound Helm", q = 2, class = 4, subclass = 4, price = 50, equip = "INVTYPE_HEAD", bind = 1, bound = true })
	M.put(0, 5, { id = 5002, name = "Tradeable Boots", q = 2, class = 4, subclass = 2, price = 40, equip = "INVTYPE_FEET", bind = 2 })
end
-- a table's keys and values as words, in order: what is saved, to compare
local function ser(v, seen)
	if type(v) ~= "table" then return tostring(v) end
	seen = seen or {}
	if seen[v] then return "(seen)" end
	seen[v] = true
	local keys = {}
	for k in pairs(v) do keys[#keys + 1] = k end
	table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
	local t = {}
	for i, k in ipairs(keys) do t[i] = tostring(k) .. "=" .. ser(v[k], seen) end
	seen[v] = nil
	return "{" .. table.concat(t, ",") .. "}"
end
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin, { splitCons = true, splitGear = true, splitConsTypes = { Scroll = false } }, { items = splitItems })
	local function cat(id) for _, r in ipairs(n.items) do if r.itemID == id then return r.cat end end end
	-- everything saved but the two tables of types, as words
	local function rest() local a, b = n.db.splitConsTypes, n.db.splitGearTypes; n.db.splitConsTypes, n.db.splitGearTypes = nil, nil; local s = ser(n.db); n.db.splitConsTypes, n.db.splitGearTypes = a, b; return s end
	local calls = {}
	local realSet = n.Set
	n.Set = function(self, key, value, ...) calls[#calls + 1] = tostring(key) .. ":" .. type(value); return realSet(self, key, value, ...) end
	local title
	GameTooltip.SetText = function(_, text) title = text end
	P:ShowPage("sections"); M.runTimers()
	check(more(P, "Consumables").summary == "Split into 8 types" and more(P, "Gear").summary == "Split by binding" and #shown(P, "toggles") == 0, skin .. ": a profile with both splits on and Scrolls turned off: the lines say so, and the pills are folded away")
	click(M, more(P, "Consumables"))
	local so = toggles(P, "Split Out")
	check(so and so.text.text == "Split Out" and not so.help:IsShown() and #shown(P, "toggles") == 1 and left(so) == left(row(P, "check", "splitCons")) + 18, skin .. ": a row of round toggles named Split Out, indented under the switch, with no help line")
	check(said(so) == "Food*|Drink*|Potions*|Elixirs*|Flasks*|Scrolls|Bandages*|Item Enhancements*|Consumables: Other*", skin .. ": one pill per type in the types' order, on unless the saved table says false (missing means split): " .. said(so))
	local ok, kinds = #pills(so) == 9 and #n.CONS_KINDS == 9, true
	for i, b in ipairs(pills(so)) do
		local want = CONS[i]
		if not (want and b.key == "splitConsTypes:" .. want[1] and b.label.text == want[2] and type(b.onSet) == "function" and not b.disabled) then ok = false end
		if not (n.CONS_KINDS[i] == want[1] and n.CONS_LABEL[want[1]] == want[2] and n.Sections:Label(n.CONS_ID[want[1]]) == want[2]) then kinds = false end
		if want[1] == "Food" then if not (b.tip == "Food" and b.tipHelp == FOOD_HELP) then ok = false end
		elseif b.tip ~= nil or b.tipHelp ~= nil then ok = false end
		if row(P, "check", "splitCons_" .. want[1]) then ok = false end
	end
	check(ok, skin .. ": each keyed by its type, with a click of its own; Food has a tooltip, the others none; the tick boxes they were are gone")
	check(kinds, skin .. ": each pill is named as its section is")
	-- pointing at Food says its name and its help; the others say nothing (the name is on the pill)
	title = nil; GameTooltip:Hide()
	local food = pill(P, "splitConsTypes:Food")
	check(M.enter(food) and title == "Food" and GameTooltip.shown and GameTooltip.owner == food and #GameTooltip.lines == 1 and GameTooltip.lines[1] == FOOD_HELP, skin .. ": pointing at Food says Food and, under it, that it includes items that are both")
	food:GetScript("OnLeave")(food)
	local quiet = not GameTooltip.shown
	for _, k in ipairs(CONS) do
		if k[1] ~= "Food" then
			title = nil; GameTooltip:Hide()
			M.enter(pill(P, "splitConsTypes:" .. k[1]))
			if title ~= nil or GameTooltip.shown then quiet = false end
		end
	end
	check(quiet, skin .. ": it goes when the pointer leaves, and pointing at any other type shows no tooltip")
	-- a pill does what its tick box did: the type splits out, or stays in Consumables
	check(cat(118) == "ConsPotion" and cat(1251) == "ConsBandage", skin .. ": (the potion and the bandage are in their own sections)")
	local before = rest()
	calls = {}
	click(M, pill(P, "splitConsTypes:Potion"))
	check(ser(n.db.splitConsTypes) == "{Potion=false,Scroll=false}" and table.concat(calls, ",") == "splitConsTypes:table" and rest() == before and n.db["splitConsTypes:Potion"] == nil,
		skin .. ": a click on Potions saves false under Potion in the saved types, through one Set, and nothing else: " .. ser(n.db.splitConsTypes))
	check(cat(118) == "Consumables" and cat(1251) == "ConsBandage" and pill(P, "splitConsTypes:Potion").on == false and pill(P, "splitConsTypes:Bandage").on == true
		and more(P, "Consumables").summary == "Split into 7 types" and more(P, "Consumables").open, skin .. ": the potion goes back to Consumables, the pill is off, the card's line follows, and it stays open")
	calls = {}
	click(M, pill(P, "splitConsTypes:Potion"))
	check(ser(n.db.splitConsTypes) == "{Scroll=false}" and table.concat(calls, ",") == "splitConsTypes:table" and rest() == before and cat(118) == "ConsPotion" and pill(P, "splitConsTypes:Potion").on == true
		and more(P, "Consumables").summary == "Split into 8 types", skin .. ": a second click removes it again (missing means split), and the potion splits out again: " .. ser(n.db.splitConsTypes))
	click(M, pill(P, "splitConsTypes:Scroll"))
	check(ser(n.db.splitConsTypes) == "{}" and pill(P, "splitConsTypes:Scroll").on == true and more(P, "Consumables").summary == "Split into 9 types", skin .. ": a click on one that is off turns it on: nothing left in the saved types")
	local kept = n.db.splitConsTypes
	click(M, pill(P, "splitConsTypes:Bandage"))
	check(n.db.splitConsTypes ~= kept and next(kept) == nil and ser(n.db.splitConsTypes) == "{Bandage=false}" and cat(1251) == "Consumables", skin .. ": each click saves a table of its own; the one saved before is not written to")
	-- the row is there only while the switch is on, and comes back as it was left
	tick(M, row(P, "check", "splitCons"), false)
	check(n.db.splitCons == false and toggles(P, "Split Out") == nil and #shown(P, "toggles") == 0 and more(P, "Consumables").open and rowsOn(P, hung(P, more(P, "Consumables"))) == "check:splitCons"
		and ser(n.db.splitConsTypes) == "{Bandage=false}" and cat(118) == "Consumables", skin .. ": the switch off: the pills go, the types stay saved, and nothing splits")
	tick(M, row(P, "check", "splitCons"), true)
	check(said(toggles(P, "Split Out")) == "Food*|Drink*|Potions*|Elixirs*|Flasks*|Scrolls*|Bandages|Item Enhancements*|Consumables: Other*" and cat(118) == "ConsPotion" and cat(1251) == "Consumables", skin .. ": on again: the pills as they were left")

	-- Gear's two kinds
	click(M, more(P, "Gear"))
	local sg = toggles(P, "Split Out")
	check(sg and #shown(P, "toggles") == 1 and said(sg) == "Gear: Soulbound*|Gear: BoE*" and not sg.help:IsShown() and left(sg) == left(row(P, "check", "splitGear")) + 18, skin .. ": Gear's Split Out row: its two kinds, both on: " .. said(sg))
	ok = #pills(sg) == 2 and #n.GEAR_KINDS == 2
	for i, b in ipairs(pills(sg)) do
		local want = GEAR[i]
		if not (b.key == "splitGearTypes:" .. want[1] and b.label.text == want[2] and b.tip == want[2] and b.tipHelp == want[3] and type(b.onSet) == "function" and n.GEAR_KINDS[i] == want[1] and n.GEAR_LABEL[want[1]] == want[2]) then ok = false end
		if row(P, "check", "splitGear_" .. want[1]) then ok = false end
		title = nil; GameTooltip:Hide()
		if not (M.enter(b) and title == want[2] and GameTooltip.shown and #GameTooltip.lines == 1 and GameTooltip.lines[1] == want[3]) then ok = false end
		b:GetScript("OnLeave")(b)
	end
	check(ok, skin .. ": each keyed by its kind and named as its section is; pointing at it says its name and the help its tick box had, word for word")
	check(cat(5001) == "GearSoulbound" and cat(5002) == "GearBoE", skin .. ": (the bound helm and the boots that can still be traded are in their sections)")
	before = rest()
	calls = {}
	click(M, pill(P, "splitGearTypes:BoE"))
	check(ser(n.db.splitGearTypes) == "{BoE=false}" and table.concat(calls, ",") == "splitGearTypes:table" and rest() == before and cat(5002) == "Gear" and cat(5001) == "GearSoulbound" and pill(P, "splitGearTypes:BoE").on == false
		and more(P, "Gear").summary == "Split by binding", skin .. ": a click on Gear: BoE saves false under BoE and nothing else, and the boots stay in Gear: " .. ser(n.db.splitGearTypes))
	-- the list lists only the split sections in use
	click(M, more(P, "Move, Pin and Hide Sections"))
	local rows = listRows(P)
	check(rows.GearSoulbound and not rows.GearBoE and rows.ConsPotion and not rows.ConsBandage and rows.Gear.text.text == "Gear: Other", skin .. ": the list of sections has Gear: Soulbound and Potions, and not the two turned off")
	click(M, more(P, "Gear"))
	click(M, pill(P, "splitGearTypes:BoE"))
	check(ser(n.db.splitGearTypes) == "{}" and cat(5002) == "GearBoE" and pill(P, "splitGearTypes:BoE").on == true, skin .. ": a second click removes it again, and the boots split out")
	click(M, pill(P, "splitGearTypes:Soulbound"))
	check(ser(n.db.splitGearTypes) == "{Soulbound=false}" and cat(5001) == "Gear" and cat(5002) == "GearBoE", skin .. ": Gear: Soulbound's pill the same")
	tick(M, row(P, "check", "splitGear"), false)
	check(toggles(P, "Split Out") == nil and more(P, "Gear").open and cat(5002) == "Gear" and ser(n.db.splitGearTypes) == "{Soulbound=false}", skin .. ": the switch off: its pills go, and all gear is in Gear")
	-- the pills' row is used again on other pages: a pill there is a plain setting again, with no click of this page's
	P:ShowPage("automation"); M.runTimers()
	local v = pill(P, "autoOpenVendor")
	calls = {}
	local types = ser(n.db.splitConsTypes)
	click(M, v)
	check(v.onSet == nil and n.db.autoOpenVendor == false and table.concat(calls, ",") == "autoOpenVendor:boolean" and ser(n.db.splitConsTypes) == types and pill(P, "autoOpenVendor").on == false,
		skin .. ": on Automations the same pills are plain settings again: a click flips Auto-Open at Vendors, and no type")
	click(M, pill(P, "autoOpenVendor"))
	n.Set = realSet
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- a saved table from before this beta reads the same: false is off, anything else is split
	local n, M, P = boot("modern", { splitCons = true, splitGear = true, splitConsTypes = { Food = false, Other = false }, splitGearTypes = { Soulbound = false } })
	P:ShowPage("sections"); M.runTimers()
	check(mores(P):find("Consumables = Split into 7 types | Gear = Split by binding", 1, true) ~= nil, "a profile saved before this beta: the lines read its types: " .. mores(P))
	click(M, more(P, "Consumables"))
	check(said(toggles(P, "Split Out")) == "Food|Drink*|Potions*|Elixirs*|Flasks*|Scrolls*|Bandages*|Item Enhancements*|Consumables: Other", "and the pills show them: " .. said(toggles(P, "Split Out")))
	click(M, more(P, "Gear"))
	check(said(toggles(P, "Split Out")) == "Gear: Soulbound|Gear: BoE*", "Gear's too: " .. said(toggles(P, "Split Out")))
	-- no saved table at all: every type splits
	n.db.splitConsTypes, n.db.splitGearTypes = nil, nil
	P:Refresh(); M.runTimers()
	check(said(toggles(P, "Split Out")) == "Gear: Soulbound*|Gear: BoE*" and more(P, "Consumables").summary == "Split into 9 types", "with no saved types every pill is on")
	click(M, pill(P, "splitGearTypes:BoE"))
	check(type(n.db.splitGearTypes) == "table" and n.db.splitGearTypes.BoE == false and n.db.splitGearTypes.Soulbound == nil, "and a click saves a table with that one kind turned off")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 7. Round toggles by themselves: a pill with a value and a click of its own
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	P:ShowPage("look"); M.runTimers()
	check(#shown(P, "toggles") == 0 and n.db.autoOpenVendor == true and n.db.autoOpenMail == true, "(Style has no round toggles; the two settings used here are on)")
	local calls = {}
	local realSet = n.Set
	n.Set = function(self, key, value, ...) calls[#calls + 1] = tostring(key) .. "=" .. tostring(value); return realSet(self, key, value, ...) end
	local got = {}
	local function told(name) return function(on) got[#got + 1] = name .. "=" .. tostring(on) end end
	n.db.autoOpenAH = false
	-- an item with a value shows it, whatever the setting its key names says
	P:Toggles("Told", {
		{ key = "autoOpenVendor", label = "Off Though Set", value = false, onSet = told("a") },
		{ key = "autoOpenAH", label = "On Though Unset", value = true, onSet = told("b") },
		{ key = "noSuchSetting:Kind", label = "On", value = true, onSet = told("c") },
		{ key = "noSuchSetting:Other", label = "Off", value = false, onSet = told("d") },
	})
	local r = toggles(P, "Told")
	check(said(r) == "Off Though Set|On Though Unset*|On*|Off", "a pill given a value shows it: off though its key's setting is on, on though it is off, and for a key that is no setting at all: " .. said(r))
	local p = pills(r)
	check(p[1].dotHole:IsShown() and not p[2].dotHole:IsShown() and not p[3].dotHole:IsShown() and p[4].dotHole:IsShown() and p[1].key == "autoOpenVendor" and p[3].key == "noSuchSetting:Kind", "it is drawn as it shows, a ring when off and a whole dot when on, and keeps its key as its name")
	-- a click tells onSet the opposite of what shows, and sets nothing by itself
	for i = 1, 4 do click(M, p[i]) end
	check(table.concat(got, ",") == "a=true,b=false,c=false,d=true" and #calls == 0 and n.db.autoOpenVendor == true and n.db.autoOpenAH == false and n.db["noSuchSetting:Kind"] == nil,
		"a click hands its onSet the opposite of what the pill shows, and no setting is set for its key: " .. table.concat(got, ","))
	check(said(toggles(P, "Told")) == "Off Though Set|On Though Unset*|On*|Off", "(the pill itself does not change: what it shows is whatever the row is next given)")
	-- onSet with no value: it shows its setting, and a click still goes to onSet
	P:ShowPage("look"); M.runTimers()
	got, calls = {}, {}
	P:Toggles("Own Click", { { key = "autoOpenVendor", label = "Vendors", onSet = told("v") }, { key = "autoOpenAH", label = "AH", onSet = told("h") } })
	r = toggles(P, "Own Click")
	check(said(r) == "Vendors*|AH", "a pill with a click of its own and no value shows its setting: " .. said(r))
	click(M, pills(r)[1]); click(M, pills(r)[2])
	check(table.concat(got, ",") == "v=false,h=true" and #calls == 0 and n.db.autoOpenVendor == true and n.db.autoOpenAH == false, "and its click goes to onSet with the opposite, not to the setting: " .. table.concat(got, ","))
	-- a disabled pill still shows checked, value or not, and does nothing
	P:ShowPage("look"); M.runTimers()
	got, calls = {}, {}
	P:Toggles("Greyed", {
		{ key = "autoOpenVendor", label = "A", value = true, disabled = true, checked = false, onSet = told("a") },
		{ key = "autoOpenAH", label = "B", value = false, disabled = true, checked = true, onSet = told("b") },
		{ key = "autoOpenMail", label = "C", disabled = true, checked = false },
		{ key = "autoOpenMail", label = "D", value = false, disabled = true },
	})
	r = toggles(P, "Greyed")
	check(said(r) == "A~|B*~|C~|D~", "a disabled pill shows what checked says, not its value nor its setting: " .. said(r))
	for i = 1, 4 do click(M, pills(r)[i]) end
	check(#got == 0 and #calls == 0 and n.db.autoOpenMail == true, "and a click on it does nothing: no onSet, no setting")
	-- an item with neither is a plain setting, as before
	P:ShowPage("look"); M.runTimers()
	got, calls = {}, {}
	P:Toggles("Plain", { { key = "autoOpenVendor", label = "Vendors" }, { key = "autoOpenAH", label = "AH", checked = true } })
	r = toggles(P, "Plain")
	check(said(r) == "Vendors*|AH" and pills(r)[1].onSet == nil and pills(r)[2].onSet == nil, "an item with neither shows its setting (checked is for a disabled pill only), and has no click of its own: " .. said(r))
	click(M, pills(r)[1])
	check(table.concat(calls, ",") == "autoOpenVendor=false" and n.db.autoOpenVendor == false and #got == 0, "a click flips its setting through Set, as before: " .. table.concat(calls, ","))
	-- a row used again: a pill loses the click and the value it had
	P:ShowPage("look"); M.runTimers()
	got, calls = {}, {}
	P:Toggles("First", { { key = "autoOpenMail", label = "Mailbox", value = false, onSet = told("old") }, { key = "autoOpenAH", label = "AH", value = true, onSet = told("old2") } })
	local first = toggles(P, "First")
	check(said(first) == "Mailbox|AH*", "(a row whose pills have values and clicks of their own)")
	P:ShowPage("look"); M.runTimers()
	P:Toggles("Second", { { key = "autoOpenMail", label = "Mailbox" }, { key = "autoOpenAH", label = "AH" } })
	r = toggles(P, "Second")
	check(r == first and said(r) == "Mailbox*|AH" and pills(r)[1].onSet == nil, "the same row given plain items shows their settings: " .. said(r))
	click(M, pills(r)[1])
	check(#got == 0 and table.concat(calls, ",") == "autoOpenMail=false" and n.db.autoOpenMail == false, "and a click flips the setting: the click the pill had before is gone")
	n.Set = realSet
	n:Set("autoOpenMail", true); n:Set("autoOpenVendor", true); M.runTimers()
	-- a value of false is a value: it is not taken for "no value"
	P:ShowPage("look"); M.runTimers()
	P:Toggles("False", { { key = "autoOpenMail", label = "Mailbox", value = false } })
	check(said(toggles(P, "False")) == "Mailbox" and n.db.autoOpenMail == true, "a value of false shows off, though the setting is on")
	P:Refresh(); M.runTimers()
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 8. A More card's own heading extras, for search results (its fifth argument)
------------------------------------------------------------------------
do
	local n, M, P = boot("modern")
	local EXTRAS = { noIcon = true, keywords = "quagga okapi" }
	-- one card drawn by hand, as a search draws it: words are the words typed; the heading itself is drawn by the page's
	-- own Head, as a search's is
	local function found(words, extras, measure)
		P:ShowPage("look"); M.runTimers()
		local inside, headed = 0, nil
		local f = { words = words, phrase = table.concat(words, " "), pageShown = true }
		if measure then f.measure, f.best = true, math.huge end
		f.origHead = function(self, text, info) headed = { text = text, info = info }; local keep = self.filter; self.filter = nil; self:Head(text, info); self.filter = keep end
		P.filter = f
		P:More("Zebra Crossing", "a line", function() inside = inside + 1; P:Check("remember", "A Row Inside") end, nil, extras)
		P.filter = nil
		return { best = f.best, headed = headed, inside = inside, head = head(P, "Zebra Crossing"), row = row(P, "check", "remember"), more = more(P, "Zebra Crossing") }
	end
	-- found by a keyword: the heading and the whole card under it
	local r = found({ "okapi" }, EXTRAS)
	check(r.headed and r.headed.text == "Zebra Crossing" and r.headed.info == EXTRAS and r.head and r.row and r.row.text.text == "A Row Inside" and not r.more and r.inside == 1,
		"while searching, a More card is a heading that takes its extras: a keyword of theirs finds the card, whole")
	check(not (r.head.info and r.head.info:IsShown()) and top(r.row) > top(r.head), "its heading has no (i), as the extras say, and the card's row is under it")
	r = found({ "quagga", "okapi" }, EXTRAS)
	check(r.head and r.row, "by two of its keywords together")
	r = found({ "zebra" }, EXTRAS)
	check(r.head and r.row and r.headed.info == EXTRAS, "by its name, as any card")
	r = found({ "row inside" }, EXTRAS)
	check(r.head and r.row, "and by a row of its own")
	r = found({ "gnu" }, EXTRAS)
	check(not r.head and not r.row and not r.headed and r.inside == 1, "a word that is none of these finds nothing of it")
	-- without the fifth argument the keyword finds nothing, as before
	r = found({ "okapi" }, nil)
	check(not r.head and not r.row and not r.headed and r.inside == 1, "a card given no extras is not found by the keyword")
	r = found({ "zebra" }, nil)
	check(r.head and r.row and r.headed.info == nil, "(it is still found by its name)")
	-- the extras are Head's own: with lines and no noIcon, the heading has an (i) that says them, and they are searched
	local INFO = { title = "About Zebras", lines = { "They cross at the dik-dik." } }
	r = found({ "dik-dik" }, INFO)
	check(r.head and r.head.info and r.head.info:IsShown() and r.head.info.title == "About Zebras" and r.head.info.lines[1] == "They cross at the dik-dik." and r.row,
		"extras with lines of their own give the heading an (i), and its words find the card")
	-- the measuring pass grades it the same way: by name first, a keyword last
	r = found({ "zebra" }, EXTRAS, true)
	check(r.best == 1 and not r.head, "ranking: a card's name starting with what was typed is the best match (and nothing is drawn while measuring)")
	r = found({ "crossing" }, EXTRAS, true)
	check(r.best == 2, "its name holding the word further in is second")
	r = found({ "okapi" }, EXTRAS, true)
	check(r.best == 3, "a keyword of its extras is third: " .. tostring(r.best))
	r = found({ "okapi" }, nil, true)
	check(r.best == math.huge, "and without the extras the keyword is no match at all")
	-- outside a search the extras change nothing: a folded card, no heading
	P:ShowPage("look"); M.runTimers()
	P:More("Zebra Crossing", "a line", function() P:Check("remember", "A Row Inside") end, nil, EXTRAS)
	local m = more(P, "Zebra Crossing")
	check(m and not m.open and m.summary == "a line" and m.key == "look/Zebra Crossing" and not head(P, "Zebra Crossing") and not row(P, "check", "remember"), "outside a search the card is a folded More card as any other")
	P:Refresh(); M.runTimers()
	check(not more(P, "Zebra Crossing") and (n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 9. Dynamic Sections
------------------------------------------------------------------------
local DYN_OPENING = "Sections that fill themselves: what you just picked up, what you starred, and your gear sets."
-- (by design since 2.0.0-beta8: "default sections"; it said "The items stay in their usual sections too")
local RECENT_HELP = "What you've picked up since logging in, newest first. The items stay in their default sections too, and Clear Recent empties the list."
local FAV_HELP = "Starred items get their own section at the top. Grey favorites can still be sold as junk."
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences: a line break where each of the
-- two spaces between this help's three sentences was)
local FROM_HELP = "Since Login: everything you've picked up since you logged in on this character.\nA /reload doesn't reset it.\nUse Clear Recent in the section's header to start it over."
local NO_SETS = "This version of the game doesn't have equipment sets."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #5)
local SETS_TEXT = "Each of your equipment sets gets its own section, with an Equip button. Items in a set can't be marked as junk and are never suggested for selling or destroying."
-- (by design since 2.0.0-beta8: "default sections"; it said "set items stay in their usual sections")
local SETS_HELP = "When off, set items stay in their default sections and are still kept safe."
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences: a line break where the space
-- between this text's two sentences was)
local NO_SETS_YET = "No gear sets yet.\nNew Gear Set... saves what you're wearing now, except your shirt and tabard."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #6)
local SETS_MANAGED = "Gear Sets are managed in Blizzard's Equipment Manager."
local DYN_FRESH = "Recent Items Options = Since login, all shown | Gear Sets = Not in this version of the game"   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #5)
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	P:ShowPage("dynamic"); M.runTimers()
	check(titled(n, P, "dynamic", "Dynamic Sections"), skin .. ": Dynamic Sections has its name as a title row, its icon in the accent, and no headed card")
	local lines = shown(P, "text")
	check(#lines == 1 and lines[1].text.text == DYN_OPENING and left(lines[1]) == 0, skin .. ": it opens with its line, as before: " .. tostring(lines[1] and lines[1].text.text))
	local c = plain(P)
	check(#shown(P, "card") == 1 and top(c) > top(lines[1]) and rowsOn(P, c) == "check:recentSection > check:__recentTab > check:favSection" and keyList(P) == "__recentTab,favSection,recentSection" and #shown(P, "seg") == 0,
		skin .. ": one plain card with the two sections you switch on and off, Recent Items (with Recent Tab under it: by design since issue #35) then Favorites, and nothing else: " .. rowsOn(P, c))
	local rec, fav = row(P, "check", "recentSection"), row(P, "check", "favSection")
	check(rec.text.text == "Recent Items" and rec.info and rec.info:IsShown() and rec.info.title == "Recent Items" and #rec.info.lines == 1 and rec.info.lines[1] == RECENT_HELP and not rec.help:IsShown() and rec.box:GetChecked() == true and left(rec) == 10,
		skin .. ": Recent Items, on as it starts, its help behind an (i)")
	check(fav.text.text == "Favorites" and fav.info and fav.info:IsShown() and fav.info.title == "Favorites" and #fav.info.lines == 1 and fav.info.lines[1] == FAV_HELP and not fav.help:IsShown() and fav.box:GetChecked() == true and left(fav) == 10,
		skin .. ": Favorites, on as it starts, its help behind an (i)")
	local cap = shown(P, "caption")
	check(#cap == 1 and cap[1].label == "More" and top(cap[1]) >= top(c) + c:GetHeight(), skin .. ": a quiet More under the card")
	check(mores(P) == DYN_FRESH and openOnes(P) == "" and more(P, "Recent Items Options").key == "dynamic/Recent Items Options" and more(P, "Gear Sets").key == "dynamic/Gear Sets"
		and top(more(P, "Gear Sets")) == top(more(P, "Recent Items Options")) + 36 and top(cap[1]) < top(more(P, "Recent Items Options")), skin .. ": two More cards, closed, each saying what it holds on a fresh profile: " .. mores(P))
	local function line(t) return tostring(more(P, t) and more(P, t).summary) end
	-- Recent Items Options is there only while Recent Items is on
	local at = top(more(P, "Recent Items Options"))
	tick(M, rec, false)
	check(n.db.recentSection == false and mores(P) == "Gear Sets = Not in this version of the game" and #shown(P, "more") == 1 and top(more(P, "Gear Sets")) == at and #shown(P, "caption") == 1,   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #5)
		skin .. ": Recent Items unticked: its options' card goes, and Gear Sets moves up to its place: " .. mores(P))
	tick(M, row(P, "check", "recentSection"), true)
	check(n.db.recentSection == true and mores(P) == DYN_FRESH and openOnes(P) == "", skin .. ": ticked again: the card is back, closed")
	tick(M, row(P, "check", "favSection"), false)
	check(n.db.favSection == false and mores(P) == DYN_FRESH, skin .. ": Favorites unticked turns it off, and changes no card")
	n:Set("favSection", true); M.runTimers()
	-- its line: what counts as recent, then how many show
	local said3 = {}
	for i, v in ipairs({ "1h", "15m", "session" }) do n:Set("recentWindow", v); M.runTimers(); said3[i] = line("Recent Items Options") end
	check(table.concat(said3, " / ") == "Last hour, all shown / Last 15 min, all shown / Since login, all shown", skin .. ": its line says what counts as recent: " .. table.concat(said3, " / "))
	local said4 = {}
	for i, v in ipairs({ 8, 16, 32, 0 }) do n:Set("recentMax", v); M.runTimers(); said4[i] = line("Recent Items Options") end
	check(table.concat(said4, " / ") == "Since login, up to 8 shown / Since login, up to 16 shown / Since login, up to 32 shown / Since login, all shown", skin .. ": and how many show: " .. table.concat(said4, " / "))
	n:Set("recentWindow", "15m"); n:Set("recentMax", 16); M.runTimers()
	check(line("Recent Items Options") == "Last 15 min, up to 16 shown", skin .. ": the two together: " .. line("Recent Items Options"))
	n:Set("recentWindow", "session"); n:Set("recentMax", 0); M.runTimers()

	-- open: the two choices that sat indented under Recent Items
	click(M, more(P, "Recent Items Options"))
	local m = more(P, "Recent Items Options")
	-- (by design since 2.0.0-beta18, Shweep: "Should Full Width Recent go into Dynamic Sections > Recent Item Options?" Yes: it
	-- is the card's third row)
	check(openOnes(P) == "Recent Items Options" and rowsOn(P, hung(P, m)) == "seg:recentWindow > seg:recentMax > check:splitViewRecentWide" and keyList(P) == "__recentTab,favSection,recentMax,recentSection,recentWindow,splitViewRecentWide" and #shown(P, "card") == 2,
		skin .. ": Recent Items Options opens to its two choices: " .. rowsOn(P, hung(P, m)))
	local from, max = row(P, "seg", "recentWindow"), row(P, "seg", "recentMax")
	check(from.text.text == "Recent Items From" and options(from) == "session=Since Login,1h=Last Hour,15m=Last 15 Min" and from.btns[1].active and from.help:IsShown() and from.help.text == FROM_HELP and left(from) == 10 and top(from) == top(m) + 36,
		skin .. ": Recent Items From, its three written buttons and its help, as it was: " .. options(from))
	check(max.text.text == "Recent Items Shown" and options(max) == "0=All,8=8,16=16,32=32" and max.btns[1].active and not max.help:IsShown() and left(max) == 10, skin .. ": Recent Items Shown, its four: " .. options(max))
	click(M, from.btns[2])
	check(n.db.recentWindow == "1h" and row(P, "seg", "recentWindow").btns[2].active and line("Recent Items Options") == "Last hour, all shown" and more(P, "Recent Items Options").open, skin .. ": pressing Last Hour sets it, and the card's line follows while it stays open")
	click(M, row(P, "seg", "recentMax").btns[3])
	check(n.db.recentMax == 16 and line("Recent Items Options") == "Last hour, up to 16 shown", skin .. ": pressing 16 sets it: " .. line("Recent Items Options"))
	-- open, it still goes with Recent Items, and comes back as it was left
	n:Set("recentSection", false); M.runTimers()
	check(more(P, "Recent Items Options") == nil and not keysShown(P).recentWindow and not keysShown(P).recentMax and #shown(P, "card") == 1, skin .. ": Recent Items off while its options are open: the card and its rows go")
	n:Set("recentSection", true); M.runTimers()
	check(openOnes(P) == "Recent Items Options" and keysShown(P).recentWindow == "seg", skin .. ": on again, they are back, open as left")

	-- Gear Sets, on a game client with no equipment sets
	click(M, more(P, "Gear Sets"))
	m = more(P, "Gear Sets")
	check(openOnes(P) == "Gear Sets" and rowsOn(P, hung(P, m)) == "text" and hasText(P, NO_SETS) and left(hasText(P, NO_SETS)) == 10 and keyList(P) == "__recentTab,favSection,recentSection" and #shown(P, "btn") == 0,
		skin .. ": Gear Sets opens to one line, that this game client has none, and Recent Items Options folds: " .. rowsOn(P, hung(P, m)))
	P:ShowPage("look"); P:ShowPage("dynamic"); M.runTimers()
	check(openOnes(P) == "Gear Sets", skin .. ": coming back to the page, Gear Sets is still the open one")
	click(M, more(P, "Gear Sets"))
	check(openOnes(P) == "" and #shown(P, "text") == 1 and #shown(P, "card") == 1, skin .. ": pressed again, it folds")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
for _, skin in ipairs(SKINS) do
	-- Gear Sets on a game client that has them
	local n, M, P = boot(skin, nil, { sets = true, items = function(M) M.put(0, 3, { id = 9301, name = "Iron Helm", q = 2, class = 4, subclass = 4, price = 100, equip = "INVTYPE_HEAD" }) end })
	local function redraw() M.fire("EQUIPMENT_SETS_CHANGED"); M.runTimers(); P:Refresh(); M.runTimers() end
	P:ShowPage("dynamic"); M.runTimers()
	local function line() return tostring(more(P, "Gear Sets").summary) end
	check(mores(P) == "Recent Items Options = Since login, all shown | Gear Sets = Shown as sections, no sets yet", skin .. ": with equipment sets in the game and none made: " .. mores(P))
	n:Set("gearSetSections", false); M.runTimers()
	check(line() == "Not shown as sections, no sets yet", skin .. ": Show Gear Sets as Sections off: " .. line())
	click(M, more(P, "Gear Sets"))
	local m = more(P, "Gear Sets")
	check(rowsOn(P, hung(P, m)) == "text > check:gearSetSections > btn:New Gear Set... > text" and hasText(P, SETS_TEXT) and hasText(P, NO_SETS_YET) and top(hasText(P, SETS_TEXT)) == top(m) + 36 and not hasText(P, NO_SETS),
		skin .. ": open with no sets: what gear sets are, the switch, New Gear Set..., and that there are none yet: " .. rowsOn(P, hung(P, m)))
	local sw = row(P, "check", "gearSetSections")
	check(sw.text.text == "Show Gear Sets as Sections" and sw.help:IsShown() and sw.help.text == SETS_HELP and sw.box:GetChecked() == false and left(sw) == 10, skin .. ": Show Gear Sets as Sections, with its help")
	M.addSet("Tank", { [1] = M.bagLoc(0, 3) }, 135000); redraw()
	check(line() == "Not shown as sections, 1 set" and more(P, "Gear Sets").open, skin .. ": one set made: " .. line())
	M.addSet("Healer", {}, 135001); redraw()
	check(line() == "Not shown as sections, 2 sets", skin .. ": two: " .. line())
	tick(M, row(P, "check", "gearSetSections"), true)
	check(n.db.gearSetSections == true and line() == "Shown as sections, 2 sets" and more(P, "Gear Sets").open, skin .. ": the switch ticked: " .. line())
	m = more(P, "Gear Sets")
	local sets = shown(P, "gset")
	check(rowsOn(P, hung(P, m)) == "text > check:gearSetSections > btn:New Gear Set... > gset > gset > text" and #sets == 2 and sets[1].name == "Healer" and sets[2].name == "Tank" and left(sets[1]) == 10
		and hasText(P, SETS_MANAGED) and not hasText(P, NO_SETS_YET), skin .. ": with sets: a row for each, by name, then where they are managed: " .. rowsOn(P, hung(P, m)))
	M.addSet("Third", {}, 135002); redraw()
	check(line() == "Shown as sections, 3 sets" and #shown(P, "gset") == 3, skin .. ": and a third: " .. line())
	check(mores(P) == "Recent Items Options = Since login, all shown | Gear Sets = Shown as sections, 3 sets" and titled(n, P, "dynamic", "Dynamic Sections"), skin .. ": the two cards together: " .. mores(P))
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 10. Custom Sections
------------------------------------------------------------------------
local CUSTOM_OPENING = "Make your own sections. Drag an item onto a section's title, or Alt+Left-click it, to move it there. Every copy of the item moves with it."
local EMPTY_HELP = "Shows your sections even when they're empty, so you can drag items onto them. Pinned sections have their own switch, in Settings > Sections > Pinned Sections."   -- (by design since 2.3.0-beta1: Show Empty Custom Sections' help names the pinned sections' own switch)
local NONE_YET = "No sections yet. New Section... makes one."
-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences: a line break where the space
-- between this text's two sentences was)
local ORDER_NOTE = "If an item fits more than one of your sections, the higher one gets it.\nUse the arrows to change their order."
local NOT_MOVED = "No items moved yet. Drag an item onto a section title, or Alt+Left-click it."
local FILL_TEXTS = { "A section can also fill itself. Give it rules with the pencil beside it, or Alt+Left-click an item and pick New Section From This Item.",
	-- (by design since 2.0.0-beta11: a line past its width breaks between its sentences: the second of these two has a
	-- line break where the space between its two sentences was; the first is shown as it was)
	"Or start from an example.\nIt opens filled in for you to look over, and nothing is made until you create it:" }
-- (by design since 2.0.0-beta8: the callout's line, the one Sections has, with what it adds while Recent Items is on. As
-- the last line of the folded card How an Item Finds Its Section it was "The first one that fits wins, so an item is
-- only ever in one section.")
local FINDS_LAST = FINDS_TEXT .. FINDS_RECENT
-- (by design since 2.0.0-beta8: one folded card. How an Item Finds Its Section, the second, is the callout under it; it
-- was a More card whose line said "The first one that fits wins".)
local CUSTOM_FRESH = "Sections That Fill Themselves = Rules, and 4 examples to start from"
-- (by design since 2.0.0-beta10: sheets are called tabs: the button "Sections on a Sheet..." is "Sections on a Tab...")
local CUSTOM_CARD = "btn:New Section... > btn:Sections on a Tab... > check:showEmptySections > "
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local S, E = n.Sections, n.SectionEditor
	P:ShowPage("custom"); M.runTimers()
	check(titled(n, P, "custom", "Custom Sections"), skin .. ": Custom Sections has its name as a title row, its icon in the accent, and no headed card")
	local lines = shown(P, "text")
	check(lines[1] and lines[1].text.text == CUSTOM_OPENING and left(lines[1]) == 0, skin .. ": it opens with its line, as before: " .. tostring(lines[1] and lines[1].text.text))
	-- the plain card: making and ordering your sections
	local c = plain(P)
	-- (by design since 2.0.0-beta8: three texts on the page, the callout's line the third; there were two)
	check(#shown(P, "card") == 1 and top(c) > top(lines[1]) and rowsOn(P, c) == CUSTOM_CARD .. "text > moved" and keyList(P) == "showEmptySections" and #shown(P, "btn") == 2 and #lines == 3 and lines[3].text.text == FINDS_LAST,
		skin .. ": one plain card: New Section..., Sections on a Tab..., Show Empty Custom Sections, that there are none yet, and the moved items: " .. rowsOn(P, c))   -- (by design since 2.0.0-beta10: sheets are called tabs: the message names the button as CUSTOM_CARD now has it)
	local se = row(P, "check", "showEmptySections")
	check(se.text.text == "Show Empty Custom Sections" and se.help:IsShown() and se.help.text == (EMPTY_HELP:gsub("them%. Pinned", "them.\nPinned")) and se.box:GetChecked() == true and left(se) == 10, skin .. ": Show Empty Custom Sections, with its help, on as it starts")   -- (by design since 2.3.0-beta1: the help's second sentence, naming the pinned sections' switch, takes the row past its width, so it breaks between the sentences)
	-- (by design since 2.0.0-beta10: sheets are called tabs: the second button is found by its name, "Sections on a Tab...")
	check(hasText(P, NONE_YET) and left(hasText(P, NONE_YET)) == 10 and shown(P, "moved")[1].text.text == NOT_MOVED and left(button(P, "New Section...")) == 10 and left(button(P, "Sections on a Tab...")) == 10,
		skin .. ": the two buttons one under the other at the card's left, and the two lines it had")
	tick(M, se, false)
	check(n.db.showEmptySections == false, skin .. ": unticking Show Empty Custom Sections turns it off")
	n:Set("showEmptySections", true); M.runTimers()
	local cap = shown(P, "caption")
	check(#cap == 1 and cap[1].label == "More" and top(cap[1]) >= top(c) + c:GetHeight(), skin .. ": a quiet More under the card")
	-- (by design since 2.0.0-beta8: one More card, closed, and under it, where the second More card was, the callout How
	-- an Item Finds Its Section, which is no More card: it has no key and no line of its own, and its box holds a row
	-- of steps and one line)
	local nt = note(P, FINDS)
	check(mores(P) == CUSTOM_FRESH and openOnes(P) == "" and more(P, "Sections That Fill Themselves").key == "custom/Sections That Fill Themselves" and more(P, "How an Item Finds Its Section") == nil
		and #shown(P, "note") == 1 and nt and nt.text.text == FINDS and nt.key == nil and nt.summary == nil and top(nt) == top(more(P, "Sections That Fill Themselves")) + 36
		and #shown(P, "notebox") == 1 and rowsOn(P, noteBox(P, nt)) == "note > steps > text", skin .. ": one More card, closed, saying what it holds, and the callout under it: " .. mores(P))
	-- (by design since 2.0.0-beta8: the callout's line shows always, so it is on the page while the card is closed; as
	-- the last line of a folded card it was not)
	check(not hasText(P, FILL_TEXTS[1]) and not button(P, "Cloth") and hasText(P, FINDS_LAST) and left(hasText(P, FINDS_LAST)) == 13 and stepsSaid(P) == STEPS, skin .. ": closed, none of the card's texts or buttons is on the page; the callout's steps and line are")
	-- New Section... opens the editor
	click(M, button(P, "New Section..."))
	check(E.frame and E.frame:IsShown() and E.frame.title.text == "New Section" and #S:Customs() == 0, skin .. ": New Section... opens the editor for a new section")
	click(M, E.frame.cancel)
	-- one section of your own: its row, under the column's heading
	local a = S:Create("Professions"); P:Refresh(); M.runTimers()
	c = plain(P)
	local rows = shown(P, "csec")
	check(rowsOn(P, c) == CUSTOM_CARD .. "csechead > csec > moved" and #rows == 1 and rows[1].id == a and rows[1].text.text:find("^Professions") and not hasText(P, NONE_YET) and not hasText(P, ORDER_NOTE),
		skin .. ": with one section of your own, its row is on the card under the Show When Empty heading: " .. rowsOn(P, c))
	-- two: the line about their order comes first
	local b = S:Create("Raid Night"); P:Refresh(); M.runTimers()
	c = plain(P)
	rows = shown(P, "csec")
	check(rowsOn(P, c) == CUSTOM_CARD .. "text > csechead > csec > csec > moved" and #rows == 2 and rows[1].id == a and rows[2].id == b and hasText(P, ORDER_NOTE) and left(hasText(P, ORDER_NOTE)) == 10,
		skin .. ": with two, the line about their order comes before them: " .. rowsOn(P, c))
	check(top(shown(P, "caption")[1]) >= top(c) + c:GetHeight() and mores(P) == CUSTOM_FRESH, skin .. ": the card grows, and the folded cards stay under it")
	-- Sections That Fill Themselves: its line counts the examples
	local examples = S.EXAMPLES
	check(#examples == 4, skin .. ": (four examples)")
	S.EXAMPLES = { examples[1] }; P:Refresh(); M.runTimers()
	check(more(P, "Sections That Fill Themselves").summary == "Rules, and 1 example to start from", skin .. ": one example: " .. tostring(more(P, "Sections That Fill Themselves").summary))
	S.EXAMPLES = { examples[1], examples[2] }; P:Refresh(); M.runTimers()
	check(more(P, "Sections That Fill Themselves").summary == "Rules, and 2 examples to start from", skin .. ": two: " .. tostring(more(P, "Sections That Fill Themselves").summary))
	S.EXAMPLES = examples; P:Refresh(); M.runTimers()
	-- open: the two texts and the examples on one row
	click(M, more(P, "Sections That Fill Themselves"))
	local m = more(P, "Sections That Fill Themselves")
	check(openOnes(P) == "Sections That Fill Themselves" and rowsOn(P, hung(P, m)) == "text > text > btn:Cloth > btn:Herbs > btn:Gear to Sell > btn:Food and Drink" and keyList(P) == "showEmptySections",
		skin .. ": Sections That Fill Themselves opens to its two texts and the four examples: " .. rowsOn(P, hung(P, m)))
	check(hasText(P, FILL_TEXTS[1]) and hasText(P, FILL_TEXTS[2]) and top(hasText(P, FILL_TEXTS[1])) == top(m) + 36 and top(hasText(P, FILL_TEXTS[1])) < top(hasText(P, FILL_TEXTS[2])) and left(hasText(P, FILL_TEXTS[2])) == 10,
		skin .. ": the two texts it had, word for word")
	local cloth, herbs, sell, food = button(P, "Cloth"), button(P, "Herbs"), button(P, "Gear to Sell"), button(P, "Food and Drink")
	check(left(cloth) == 10 and left(herbs) == left(cloth) + cloth:GetWidth() + 6 and left(sell) == left(herbs) + herbs:GetWidth() + 6 and left(food) == left(sell) + sell:GetWidth() + 6
		and top(cloth) == top(herbs) and top(herbs) == top(sell) and top(sell) == top(food) and top(cloth) > top(hasText(P, FILL_TEXTS[2])), skin .. ": the examples on one row under them, left to right")
	click(M, herbs)
	check(E.frame:IsShown() and E.frame.title.text == "New Section" and E.frame.edit:GetText() == "Herbs" and #S:Customs() == 2, skin .. ": an example opens the editor filled in, and nothing is made yet")
	click(M, E.frame.cancel)
	-- How an Item Finds Its Section
	-- (by design since 2.0.0-beta8: it is the callout at the foot of the page, not a folded card. It cannot be opened or
	-- folded, and opening nothing it folds nothing: Sections That Fill Themselves, opened above, stays open over it.
	-- The five checks that opened it, read it, came back to it and folded it are these five of the callout: where it
	-- stands and what it holds; its order, as a row of steps where it was one line of text with "  >  " between
	-- ("Your sections" was "Your sections, top to bottom", "Its default section" was "Its usual section"), and its
	-- line; the order without Favorites; that it is as it was on coming back; and that it stays when the card over it
	-- folds, with no click of its own.)
	m = more(P, "Sections That Fill Themselves")
	nt = note(P, FINDS)
	local nb = noteBox(P, nt)
	local t = shown(P, "text")
	local steps = shown(P, "steps")[1]
	check(openOnes(P) == "Sections That Fill Themselves" and #shown(P, "note") == 1 and #shown(P, "steps") == 1 and rowsOn(P, nb) == "note > steps > text" and button(P, "Cloth") ~= nil
		and top(nt) == top(hung(P, m)) + hung(P, m):GetHeight() + 8, skin .. ": How an Item Finds Its Section stands under the open card, which it does not fold: its steps and its line: " .. rowsOn(P, nb))
	local tr, tg, tb = n.Skins:Color("text")
	local inText, chips = true, 0
	for _, c in ipairs(steps.chips) do if c:IsShown() then chips = chips + 1; if not (same(c.label.textColor, tr, tg, tb) and c.name == c.label.text) then inText = false end end end
	check(stepsSaid(P) == STEPS and chips == 5 and inText and top(steps) == top(nt) + 26 and left(steps) == 13 and t[#t].text.text == FINDS_LAST and top(t[#t]) > top(steps) and left(t[#t]) == 13,
		skin .. ": the order an item is looked at, a step each in the text color, then that it goes to the first one that fits: " .. stepsSaid(P))
	n:Set("favSection", false); M.runTimers()
	-- (by design since 2.0.0-beta10: the callout's steps: "Default section"; it was "Its default section")
	check(stepsSaid(P) == "Junk > Moved by hand > Your sections > Default section" and note(P, FINDS) ~= nil and more(P, "Sections That Fill Themselves").open, skin .. ": with Favorites off it is not in the order, the card still open")
	n:Set("favSection", true); M.runTimers()
	P:ShowPage("sections"); P:ShowPage("custom"); M.runTimers()
	check(openOnes(P) == "Sections That Fill Themselves" and note(P, FINDS) ~= nil and stepsSaid(P) == STEPS and hasText(P, FINDS_LAST) ~= nil, skin .. ": coming back to the page, it is as it was, under the card left open")
	local at = top(note(P, FINDS))
	click(M, more(P, "Sections That Fill Themselves"))
	nt = note(P, FINDS)
	check(openOnes(P) == "" and hasText(P, FINDS_LAST) and #shown(P, "card") == 1 and #shown(P, "notebox") == 1 and nt:GetScript("OnClick") == nil and top(nt) < at and top(nt) == top(more(P, "Sections That Fill Themselves")) + 36, skin .. ": the card over it folded, it stays and moves up; it has no click of its own")
	-- (since 2.0.0-beta8) its line says Recent Items is the one exception only while Recent Items is on
	n:Set("recentSection", false); M.runTimers()
	check(hasText(P, FINDS_TEXT) and not hasText(P, FINDS_LAST) and stepsSaid(P) == STEPS, skin .. ": with Recent Items off, its line stops at the first sentence")
	n:Set("recentSection", true); M.runTimers()
	check((n.errors or 0) == 0, skin .. ": no errors")
end
do
	-- with gear sets showing as sections, an item's gear set leads the order
	-- (by design since 2.0.0-beta8: the order is the callout's row of steps, there without a click; it was the first line
	-- of the folded card, "Its gear set  >  Junk  >  Favorites  >  Moved by hand  >  Your sections, top to bottom  >  Its
	-- usual section")
	local n, M, P = boot("modern", nil, { sets = true })
	P:ShowPage("custom"); M.runTimers()
	-- (by design since 2.0.0-beta10: the callout's steps: "Gear set"; it was "Its gear set")
	check(stepsSaid(P) == "Gear set > " .. STEPS and #shown(P, "more") == 1, "with gear sets showing as sections, an item's gear set comes first: " .. stepsSaid(P))
	n:Set("gearSetSections", false); M.runTimers()
	check(stepsSaid(P) == STEPS, "and not while they do not show")
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- 11. Global Inv Sections
------------------------------------------------------------------------
local GLOBAL_OPENING = "These apply to Global Inventory, the globe button, on every character. They aren't part of any profile, so switching profile or character doesn't change them."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 4 #6)
local GLOBAL_TEXT = "Global Inventory always uses BagSmith's standard sections in their standard order. Consumables and Gear aren't split, and custom sections, moved items, pinned sections, Favorites, Recent and gear sets don't appear there. Your own section settings apply to your bags and bank."
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	P:ShowPage("globalsections"); M.runTimers()
	check(titled(n, P, "globalsections", "Global Inv Sections"), skin .. ": Global Inv Sections has its name as a title row, the globe in the accent, and no headed card")
	local lines = shown(P, "text")
	local c = plain(P)
	check(#lines == 2 and lines[1].text.text == GLOBAL_OPENING and left(lines[1]) == 0 and top(lines[1]) < top(c), skin .. ": it opens with the line about Global Inventory's settings living outside your profiles: " .. tostring(lines[1] and lines[1].text.text))
	check(#shown(P, "card") == 1 and rowsOn(P, c) == "pick:__globalGrp > text" and keyList(P) == "__globalGrp" and lines[2].text.text == GLOBAL_TEXT and left(lines[2]) == 10,
		skin .. ": one plain card: Open with Sections, then the text about Global Inventory's sections: " .. rowsOn(P, c))
	check(#shown(P, "caption") == 0 and #shown(P, "more") == 0 and #shown(P, "seg") == 0 and #shown(P, "check") == 0, skin .. ": and nothing else: no More, no folded card")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 12. Every setting the four pages had is still there: its key, its name, its help
------------------------------------------------------------------------
-- what each page held before this beta: each setting's key, the kind of row it was, its name, and its help
local WAS = {
	{ "sections", {
		{ "grp", "seg", "Open with Sections" },
		-- (by design since issue #35: All Tab Shows Combined, right under Open with Sections)
		{ "allCombined", "check", "All Tab Shows Combined", "Your All tab shows every item in one grid, and your other tabs keep their sections." },
		{ "allNoExtraSections", "check", "Hide Extra Sections on All", "Hides Recent, Favorites, Gear Sets and pinned sections on the All tab. Your other tabs keep them." },
		{ "remember", "check", "Remember Which Sections Are Collapsed" },
		{ "sectionValues", "check", "Show Section Values", VALUES_HELP },
		-- (by design since 2.0.0-beta18: the switch named in its line, and its name without "(All and By Bag)"; the reagent row
		-- says Combined; and Full-Width Pinned is on this page now, which was on Style)
		{ "keys", "check", "Keys in Their Own Section", KEYS_HELP },
		-- (by design since 2.0.0-beta10: Reagent Bag Slot: the row is named "Reagent Bag Slot (Sections: All)" and its help
		-- says "this slot's items"; it was "Reagent Bag (Sections: All)". Its key and what it saves are unchanged.)
		{ "reagent", "seg", "Reagent Bag Slot (Sections: Combined)", REAGENT_HELP },
		{ "splitCons", "check", "Split Consumables by Type", CONS_HELP },
		{ "splitGear", "check", "Split Gear by Binding", GEAR_HELP },
		{ "pinnedHighlight", "check", "Highlight Pinned Sections", HIGHLIGHT_HELP },
		{ "pinnedHighlightAlpha", "step", "Highlight Opacity" },
		{ "showEmptyPinned", "check", "Show Empty Pinned Sections", "Keeps your pinned sections in place even when they're empty, so you can drag items onto them. Your other sections follow Show Empty Custom Sections, in Settings > Custom Sections." },   -- (by design since 2.3.0-beta1: Show Empty Pinned Sections joins the Pinned Sections card, before Full-Width Pinned)
		{ "splitViewPinnedWide", "check", "Full-Width Pinned", "Gives each pinned section its own full-width row instead of sharing space with other sections. Works with Split View and Compact View, under Icons View Layout in Settings > Style." },   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #4)
	} },
	{ "dynamic", {
		{ "recentSection", "check", "Recent Items", RECENT_HELP },
		-- (by design since issue #35: Recent Tab, under Recent Items, its help behind an (i))
		{ "__recentTab", "check", "Recent Tab", "The same items on a tab of their own, right after All, in your sections. Right-click the tab to clear it. With the tab on, you can turn Recent Items off to keep your other tabs tidy." },
		{ "recentWindow", "seg", "Recent Items From", FROM_HELP },
		{ "recentMax", "seg", "Recent Items Shown" },
		-- (by design since 2.0.0-beta18: Full-Width Recent is with Recent Items' options now, which was on Style)
		{ "splitViewRecentWide", "check", "Full-Width Recent", "Gives Recent Items its own full-width row instead of sharing space with other sections. Works with Split View and Compact View, under Icons View Layout in Settings > Style." },   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #4)
		{ "favSection", "check", "Favorites", FAV_HELP },
		{ "gearSetSections", "check", "Show Gear Sets as Sections", SETS_HELP },
	} },
	{ "custom", { { "showEmptySections", "check", "Show Empty Custom Sections", EMPTY_HELP } } },
	{ "globalsections", { { "__globalGrp", "seg", "Open with Sections" } } },
}
-- the three that are picture cards now; every other row is the kind it was
-- (by design since 2.0.0-beta8: four. Highlight Pinned Sections, a tick box until then, is a picture row too.)
local NOW_PICTURES = { grp = true, reagent = true, __globalGrp = true, pinnedHighlight = true }
-- a row's help, wherever it now is: the line under it, or the one line behind its (i)
local function helpOf(w)
	if w.help and w.help:IsShown() then return w.help.text end
	if w.info and w.info:IsShown() and #w.info.lines == 1 then return w.info.lines[1] end
end
local function anyRows(P, key) local t = {}; for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do if w.key == key then t[#t + 1] = { w, pool } end end end; return t end
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin, { splitCons = true, splitGear = true, pinnedHighlight = true }, { sets = true })
	local saved = ser(n.db)
	local had = {}
	for _, page in ipairs(WAS) do
		P:ShowPage(page[1]); M.runTimers()
		openAll(P, M)
		local missing, wrong, keys = {}, {}, {}
		for _, was in ipairs(page[2]) do
			local found = anyRows(P, was[1])
			keys[#keys + 1] = was[1]
			if #found == 0 then missing[#missing + 1] = was[1]
			else
				local w, pool = found[1][1], found[1][2]
				if #found ~= 1 then wrong[#wrong + 1] = was[1] .. " is on the page " .. #found .. " times" end
				if pool ~= (NOW_PICTURES[was[1]] and "pick" or was[2]) then wrong[#wrong + 1] = was[1] .. " is a " .. pool .. " row" end
				if w.text.text ~= was[3] then wrong[#wrong + 1] = was[1] .. " is named " .. tostring(w.text.text) end
				-- (by design since 2.1.0-beta1: Open with Sections has a line in Settings, that it is for your bags; it had none)
				local wantHelp = was[4]
				if was[1] == "grp" and wantHelp == nil then wantHelp = P.ROWS.grp.settingsHelp end
				local gotHelp = helpOf(w)
				if gotHelp and wantHelp and gotHelp ~= wantHelp then gotHelp = (gotHelp:gsub("\n", " ")) end
				if gotHelp ~= wantHelp then wrong[#wrong + 1] = was[1] .. "'s help is " .. tostring(helpOf(w)) end
			end
		end
		check(#missing == 0, skin .. ": " .. page[1] .. ": with every card open, each setting the page had is there under its key (missing: " .. table.concat(missing, ",") .. ")")
		check(#wrong == 0, skin .. ": " .. page[1] .. ": each once, the kind of row it was (but the picture rows), with the name and the help it had (" .. table.concat(wrong, "; ") .. ")")
		local got = {}
		for k, kind in pairs(keysShown(P)) do if kind ~= "pill" then got[#got + 1] = k end end
		table.sort(got); table.sort(keys)
		check(table.concat(got, ",") == table.concat(keys, ","), skin .. ": " .. page[1] .. ": and no other: " .. table.concat(got, ","))
		-- (since 2.0.0-beta8: and its callouts by title, with what their rows of steps say)
		local notes = {}
		for _, w in ipairs(shown(P, "note")) do notes[#notes + 1] = w.title end
		had[page[1]] = { texts = table.concat(texts(P), "\n"), mores = #shown(P, "more"), cards = #shown(P, "card"), heads = #shown(P, "head"), notes = table.concat(notes, "|"), steps = stepsSaid(P) }
		if page[1] == "sections" then
			-- the types the two splits split out: a pill each where it was a tick box each, with its name and its help
			local okPills, count = true, 0
			for _, list in ipairs({ { "splitConsTypes:", CONS, "splitCons_" }, { "splitGearTypes:", GEAR, "splitGear_" } }) do
				for _, k in ipairs(list[2]) do
					local b, times = nil, 0
					for _, r in ipairs(shown(P, "toggles")) do for _, x in ipairs(pills(r)) do if x.key == list[1] .. k[1] then b = x; times = times + 1 end end end
					count = count + times
					local help = k[3] or (k[1] == "Food" and FOOD_HELP) or nil
					if not (b and times == 1 and b.label.text == k[2] and b.tipHelp == help and b.on == true) then okPills = false end
					if #anyRows(P, list[3] .. k[1]) ~= 0 then okPills = false end
				end
			end
			check(okPills and count == 11 and #shown(P, "toggles") == 2, skin .. ": sections: the eleven types are there once each as pills, each with the name and the help its tick box had")
			check(options(row(P, "pick", "grp")) == "none=Combined,type=By Section,bag=By Bag" and options(row(P, "pick", "reagent")) == "inline=Mixed In,lane=Own Section", skin .. ": sections: the two choices keep their options and their names")
			-- (since 2.0.0-beta8) the highlight's two cards stand for the switch's on and off
			check(options(row(P, "pick", "pinnedHighlight")) == "true=Highlighted,false=Off" and cardNames(row(P, "pick", "pinnedHighlight")) == "Highlighted*|Off", skin .. ": sections: Highlight Pinned Sections' two cards are its on and its off, the one saved marked")
		elseif page[1] == "dynamic" then
			check(options(row(P, "seg", "recentWindow")) == "session=Since Login,1h=Last Hour,15m=Last 15 Min" and options(row(P, "seg", "recentMax")) == "0=All,8=8,16=16,32=32", skin .. ": dynamic: the two choices keep their options and their names")
		elseif page[1] == "globalsections" then
			check(options(row(P, "pick", "__globalGrp")) == "none=Combined,type=By Section", skin .. ": globalsections: its choice keeps its options and their names")
		end
		P.moreOpen = {}
	end
	-- the words the pages had are still there, each once, in the order they had within a card
	-- (by design since 2.0.0-beta8: the sentence about which section an item goes to is the callout's, last on the page,
	-- with its order as steps, where it was the first card's own text, second on the page. Still five More cards, one
	-- of them new and one gone, and six cards with all of them open.)
	-- (by design since 2.0.0-beta10: the callout's steps: the first, with gear sets showing, is "Gear set"; it was "Its
	-- gear set". Here and in Custom Sections' check below.)
	check(had.sections.texts == table.concat({ OPENING, ORDER_TEXTS[1], ORDER_TEXTS[2], ORDER_TEXTS[3], ORDER_TEXTS[4], WHICH_TEXT }, "\n") and had.sections.mores == 5 and had.sections.cards == 6 and had.sections.heads == 0
		and had.sections.notes == FINDS and had.sections.steps == "Gear set > " .. STEPS, skin .. ": Sections' texts are all there, word for word, each under its card")
	check(had.dynamic.texts == table.concat({ DYN_OPENING, SETS_TEXT, NO_SETS_YET }, "\n") and had.dynamic.mores == 2 and had.dynamic.cards == 3 and had.dynamic.heads == 0 and had.dynamic.notes == "" and had.dynamic.steps == "", skin .. ": Dynamic Sections' too")
	-- (by design since 2.0.0-beta8: the order an item is looked at is the callout's row of steps; it was a text, "Its gear
	-- set  >  Junk  >  Favorites  >  Moved by hand  >  Your sections, top to bottom  >  Its usual section". And the page
	-- has one More card and, with it open, two cards; the callout was the second More card, and its card the third.)
	check(had.custom.texts == table.concat({ CUSTOM_OPENING, NONE_YET, FILL_TEXTS[1], FILL_TEXTS[2], FINDS_LAST }, "\n") and had.custom.steps == "Gear set > " .. STEPS and had.custom.notes == FINDS
		and had.custom.mores == 1 and had.custom.cards == 2 and had.custom.heads == 0, skin .. ": Custom Sections' too")
	check(had.globalsections.texts == GLOBAL_OPENING .. "\n" .. GLOBAL_TEXT and had.globalsections.mores == 0 and had.globalsections.cards == 1 and had.globalsections.heads == 0, skin .. ": and Global Inv Sections'")
	-- nothing saved changed by looking
	check(ser(n.db) == saved, skin .. ": opening the four pages and every card on them saves nothing")
	check(n.Inventory:Settings().grp == "type" and n.db.grp == "type" and n.db.reagent == "lane" and n.db.keys == true and n.db.remember == true and n.db.sectionValues == true and n.db.recentWindow == "session" and n.db.recentMax == 0,
		skin .. ": the defaults are the ones the pages always started from")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 13. Search sees through the fold, and finds every row by what it was found by
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin, { splitCons = true, splitGear = true, pinnedHighlight = true })
	local pics = P.PICTURES
	P:ShowPage("look"); M.runTimers()
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	local function settings() local t = {}; for k, kind in pairs(keysShown(P)) do if kind ~= "pill" then t[#t + 1] = k end end; table.sort(t); return table.concat(t, ",") end
	local NOTHING = "No results found. Try different words."

	-- the plain card's rows, under its name as a heading
	local k = find("open with sections")
	check(k.grp == "pick" and k.__globalGrp == "pick" and settings() == "__globalGrp,grp" and titles(P) == "Results:|Sections|Global Inv Sections" and under(P, row(P, "pick", "grp")) == "Sections"
		and under(P, row(P, "pick", "__globalGrp")) == "Global Inv Sections", skin .. ": from another page, Open with Sections finds both rows of that name, each under its page and its card's name: " .. heads(P))
	check(#shown(P, "more") == 0 and #shown(P, "caption") == 0 and #shown(P, "pagetitle") == 0 and #shown(P, "card") == 2, skin .. ": in the results a card is a heading: no fold, no quiet More, no page title row")
	check(card(P, "grp", "bag").drawn == #pics.grp.bag() and card(P, "__globalGrp", "none").drawn == #pics.grp.none(), skin .. ": a picture row in the results has its drawings")
	click(M, card(P, "grp", "none"))
	check(n.db.grp == "none" and P:Searching() and card(P, "grp", "none").active, skin .. ": and is the real thing: pressing None sets it, the search still open")
	n:Set("grp", "type"); M.runTimers()
	k = find("by bag")
	-- (by design since 2.0.0-beta10: Reagent Bag Slot: the heading the two rows are under is "Keys & Reagent Bag Slot")
	check(k.grp == "pick" and k.keys == "check" and k.reagent == "pick" and not k.__globalGrp and under(P, row(P, "pick", "grp")) == "Sections" and under(P, row(P, "check", "keys")) == "Keys & Reagent Bag Slot"
		and under(P, row(P, "pick", "reagent")) == "Keys & Reagent Bag Slot", skin .. ": by bag finds Open with Sections by an option's name, Keys by its name and Reagent Bag Slot by its help, and not Global Inventory's row")
	k = find("remember which")
	check(settings() == "remember" and heads(P) == "Sections" and titles(P) == "Results:|Sections", skin .. ": Remember Which Sections Are Collapsed, by its name, alone under Sections: " .. settings())
	k = find("hover a section")
	check(settings() == "sectionValues" and heads(P) == "Sections" and row(P, "check", "sectionValues").info:IsShown(), skin .. ": Show Section Values, by the words behind its (i): " .. settings())
	k = find("show section values")
	check(settings() == "sectionValues", skin .. ": and by its name")
	k = find("goldicon")
	check(next(k) == nil and hasText(P, NOTHING), skin .. ": the name of the coin's picture file in that help is not something a player reads: it finds nothing")
	k = find("sections")
	-- (by design since 2.0.0-beta8: Sections' headings follow its cards. Which Section an Item Goes To, the second, is
	-- gone; Pinned Sections comes before Move, Pin and Hide Sections; and the callout How an Item Finds Its Section is
	-- the page's last heading, as it is Custom Sections' last. It was "Sections|Which Section an Item Goes To|Keys &
	-- Reagent Bag|Consumables|Gear|Move, Pin and Hide Sections|Custom Sections|Sections That Fill Themselves|How an Item
	-- Finds Its Section|Dynamic Sections|...".)
	-- (by design since 2.0.0-beta10: the order of More on Sections, and Reagent Bag Slot: Sections' headings follow its
	-- cards again. It was "Sections|Keys & Reagent Bag|Consumables|Gear|Pinned Sections|Move, Pin and Hide Sections|How
	-- an Item Finds Its Section|Custom Sections|...".)
	check(heads(P):find("^Sections|Move, Pin and Hide Sections|Pinned Sections|Keys & Reagent Bag Slot|Consumables|Gear|How an Item Finds Its Section|Custom Sections|Sections That Fill Themselves|How an Item Finds Its Section|Dynamic Sections|Recent Items Options|Gear Sets|Global Inv Sections|")
		and k.grp and k.keys and k.splitCons and k.splitGear and k.pinnedHighlight and k.recentWindow and k.showEmptySections and k.__globalGrp and k["splitConsTypes:Food"] == "pill" and k["splitGearTypes:BoE"] == "pill",
		skin .. ": the page's name finds all four pages whole, each card's name a heading, in the pages' order: " .. heads(P))

	-- Keys & Reagent Bag: its More card's name is the heading
	-- (by design since 2.0.0-beta10: Reagent Bag Slot: that heading is "Keys & Reagent Bag Slot", in this check and in the
	-- two below that read it; the row's help says "this slot's items", so the words typed to find it by its help are
	-- "sorts this slot's" where they were "sorts reagent-bag")
	k = find("keys in their own")
	check(settings() == "keys" and heads(P) == "Keys & Reagent Bag Slot", skin .. ": Keys in Their Own Section, under its card's name as a heading (the fold does not count): " .. heads(P))
	k = find("always gives keys")
	check(settings() == "keys", skin .. ": and by its help")
	k = find("mixed in")
	check(settings() == "reagent" and heads(P) == "Keys & Reagent Bag Slot" and card(P, "reagent", "lane").drawn == #pics.reagent.lane(), skin .. ": Reagent Bag Slot by an option's name, with its drawings: " .. settings())
	-- (by design since 2.0.0-beta18: its help names the Sections switch, "this slot's items are sorted by type"; the words
	-- typed were "sorts this slot's")
	k = find("slot's items are sorted")
	check(settings() == "reagent", skin .. ": and by its help")
	k = find("keys & reagent bag")
	check(settings() == "keys,reagent" and heads(P) == "Keys & Reagent Bag Slot", skin .. ": the card's name finds its two rows: " .. settings())

	-- Consumables and Gear: the switch, and the pills' row
	k = find("split consumables by type")
	check(k.splitCons == "check" and under(P, row(P, "check", "splitCons")) == "Consumables" and settings() == "splitCons", skin .. ": Split Consumables by Type, under Consumables: " .. heads(P))
	k = find("turn a type off")
	check(settings() == "splitCons" and #shown(P, "toggles") == 0, skin .. ": by its help, alone")
	k = find("item enhancements")
	local so = toggles(P, "Split Out")
	check(so and #pills(so) == 9 and k["splitConsTypes:Enhance"] == "pill" and k.splitCons == "check" and under(P, so) == "Consumables" and top(row(P, "check", "splitCons")) < top(so) and #shown(P, "toggles") == 1,
		skin .. ": a type's name finds the Split Out row, whole, and brings the switch it belongs to, under Consumables: " .. heads(P))
	check(left(title(P, "Sections")) == 0 and left(head(P, "Consumables")) == 0 and left(row(P, "check", "splitCons")) == 10 and row(P, "check", "splitCons"):GetWidth() == 493 and left(so) == 28 and so:GetWidth() == 475,
		skin .. ": in the results the page's name and the card's heading are at the left edge, the switch at the card's inset and the pills' row a step in under it, as on the page")
	k = find("both food and drink")
	so = toggles(P, "Split Out")
	check(so and #pills(so) == 9 and k.splitCons == "check" and settings() == "splitCons" and heads(P) == "Consumables", skin .. ": the help Food's tick box had finds it too: " .. heads(P))
	click(M, pill(P, "splitConsTypes:Drink"))
	check(n.db.splitConsTypes.Drink == false and P:Searching() and pill(P, "splitConsTypes:Drink").on == false, skin .. ": a pill in the results works: a click turns Drink off")
	click(M, pill(P, "splitConsTypes:Drink"))
	k = find("split out")
	check(#shown(P, "toggles") == 2 and k.splitCons == "check" and k.splitGear == "check" and k["splitConsTypes:Food"] == "pill" and k["splitGearTypes:Soulbound"] == "pill" and ("|" .. heads(P) .. "|"):find("|Consumables|Gear|", 1, true) ~= nil,
		skin .. ": Split Out, the rows' own name, finds both, each with its switch: " .. heads(P))
	local inSteps = left(head(P, "Consumables")) == 0 and left(head(P, "Gear")) == 0 and left(row(P, "check", "splitCons")) == 10 and left(row(P, "check", "splitGear")) == 10
	for _, r in ipairs(shown(P, "toggles")) do if left(r) ~= 28 or r:GetWidth() ~= 475 then inSteps = false end end
	check(inSteps and under(P, shown(P, "toggles")[1]) == "Consumables" and under(P, shown(P, "toggles")[2]) == "Gear", skin .. ": each card's heading at the left edge, its switch at the card's inset, its pills a step in: the second card is not pushed in by the first")
	k = find("split gear by binding")
	check(k.splitGear == "check" and settings() == "splitGear" and under(P, row(P, "check", "splitGear")) == "Gear", skin .. ": Split Gear by Binding, under Gear: " .. heads(P))
	k = find("bop")
	check(settings() == "splitGear" and heads(P) == "Gear", skin .. ": and by a keyword of its own, as before: " .. settings())
	k = find("still trade it")
	so = toggles(P, "Split Out")
	check(so and #pills(so) == 2 and k["splitGearTypes:BoE"] == "pill" and k.splitGear == "check" and under(P, so) == "Gear" and under(P, row(P, "check", "splitGear")) == "Gear" and top(row(P, "check", "splitGear")) < top(so), skin .. ": the help Gear: BoE's tick box had finds the kinds' row, with its switch: " .. heads(P))
	k = find("once it's bound")
	check(k["splitGearTypes:Soulbound"] == "pill" and k.splitGear == "check" and heads(P) == "Gear", skin .. ": and Gear: Soulbound's")
	k = find("consumables")
	check(k.splitCons == "check" and k["splitConsTypes:Other"] == "pill" and head(P, "Consumables") and #shown(P, "list") >= 1, skin .. ": Consumables finds its card whole")
	n:Set("splitCons", false); n:Set("splitGear", false); M.runTimers()
	k = find("item enhancements")
	check(next(k) == nil and #shown(P, "toggles") == 0, skin .. ": with the split off its types are not on the page, so their names find nothing, as before")
	k = find("split out")
	check(not k.splitCons and not k.splitGear and #shown(P, "toggles") == 0, skin .. ": nor does Split Out")
	n:Set("splitCons", true); n:Set("splitGear", true); M.runTimers()

	-- Move, Pin and Hide Sections
	-- (by design since 2.0.0-beta8: Highlight Pinned Sections and its opacity are listed under Pinned Sections, the card
	-- they moved to, and the highlight is a picture row, pool pick. They were under Move, Pin and Hide Sections, the
	-- highlight a tick box, pool check.)
	k = find("highlight pinned")
	check(settings() == "pinnedHighlight" and k.pinnedHighlight == "pick" and heads(P) == "Pinned Sections" and #shown(P, "list") == 0 and #shown(P, "listhead") == 0, skin .. ": Highlight Pinned Sections, under its card's name: " .. heads(P))
	k = find("highlight opacity")
	check(settings() == "pinnedHighlight,pinnedHighlightAlpha" and heads(P) == "Pinned Sections", skin .. ": Highlight Opacity, with the switch it belongs to: " .. settings())
	check(left(head(P, "Pinned Sections")) == 0 and left(row(P, "pick", "pinnedHighlight")) == 10 and left(row(P, "step", "pinnedHighlightAlpha")) == 28 and top(row(P, "pick", "pinnedHighlight")) < top(row(P, "step", "pinnedHighlightAlpha")),
		skin .. ": the switch at the card's inset, Highlight Opacity a step in under it")
	-- (since 2.0.0-beta8) the new card by its own name, and the highlight by what its cards are called
	k = find("pinned sections")
	check(k.pinnedHighlight == "pick" and k.pinnedHighlightAlpha == "step" and head(P, "Pinned Sections") and under(P, row(P, "pick", "pinnedHighlight")) == "Pinned Sections" and under(P, row(P, "step", "pinnedHighlightAlpha")) == "Pinned Sections"
		and card(P, "pinnedHighlight", true).drawn == #pics.pinnedHighlight[true]() and card(P, "pinnedHighlight", false).drawn == #pics.pinnedHighlight[false](), skin .. ": Pinned Sections, the card's name, finds it whole, the highlight with its drawings: " .. heads(P))
	k = find("highlighted")
	check(settings() == "pinnedHighlight" and heads(P) == "Pinned Sections", skin .. ": Highlighted, the name of one of its cards, finds the highlight: " .. settings())
	-- (by design since 2.0.0-beta8: the card whole no longer holds the highlight or its opacity; it did)
	k = find("move, pin and hide")
	check(hasText(P, ORDER_TEXTS[1]) and hasText(P, ORDER_TEXTS[4]) and #shown(P, "list") == 1 and #shown(P, "listhead") == 1 and not k.pinnedHighlight and not k.pinnedHighlightAlpha and settings() == "" and heads(P) == "Move, Pin and Hide Sections",
		skin .. ": the card's name finds it whole: its texts and the list under its headings, and not the highlight")
	-- the words its heading was found by are still its own, though it is a folded card now
	local okWords, missed = true, {}
	for _, word in ipairs({ "order", "section order", "sort", "arrange", "pin", "pinned", "top", "hide", "hidden", "show", "vendor", "vendors", "auction house", "ah" }) do
		find(word)
		local h = head(P, "Move, Pin and Hide Sections")
		-- (by design since 2.0.0-beta8: the card whole ends with its list. The highlight, which was its last row, is not
		-- part of it: it is there only for the two words its own card answers to, pin and pinned, and then under that
		-- card's name, Pinned Sections.)
		local hl = row(P, "pick", "pinnedHighlight")
		local itsOwn = word == "pin" or word == "pinned"
		if not (h and not (h.info and h.info:IsShown()) and hasText(P, ORDER_TEXTS[1]) and hasText(P, ORDER_TEXTS[2]) and hasText(P, ORDER_TEXTS[3]) and hasText(P, ORDER_TEXTS[4]) and select(3, listRows(P)) and under(P, select(3, listRows(P))) == "Move, Pin and Hide Sections" and box(listRows(P).Gear, "pin")
			and under(P, hasText(P, ORDER_TEXTS[1])) == "Move, Pin and Hide Sections" and row(P, "check", "pinnedHighlight") == nil and ((itsOwn and hl and under(P, hl) == "Pinned Sections") or (not itsOwn and not hl))) then okWords = false; missed[#missed + 1] = word end
	end
	check(okWords, skin .. ": each of the old heading's fourteen keywords still finds the card whole, its heading with no (i) " .. table.concat(missed, ", "))
	k = find("arrange")
	local rows, order = listRows(P)
	-- (by design since 2.0.0-beta8: the card holds no setting now; it held the highlight and its opacity)
	check(settings() == "" and next(k) == nil and heads(P) == "Move, Pin and Hide Sections" and titles(P) == "Results:|Sections" and #shown(P, "text") == 4 and rows.Gear and box(rows.Gear, "pin") and #order == #n.db.laneOrder,
		skin .. ": arrange, a word only that heading had, finds it and nothing else: " .. heads(P))
	-- (by design since 2.0.0-beta8: the name of the card that is gone finds the callout that took its place, under the
	-- callout's own name, How an Item Finds Its Section, with its steps and its line; and Custom Sections has the same
	-- callout, so it is found there too. It found one heading of that name on Sections, over the card's one text.)
	k = find("which section an item goes to")
	local found = hasText(P, WHICH_TEXT)
	check(next(k) == nil and heads(P) == FINDS .. "|" .. FINDS and titles(P) == "Results:|Sections|Custom Sections" and found and under(P, found) == FINDS and #shown(P, "text") == 2 and stepsSaid(P) == STEPS .. " / " .. STEPS
		and #shown(P, "note") == 0 and #shown(P, "notebox") == 0 and not (head(P, FINDS).info and head(P, FINDS).info:IsShown()) and left(shown(P, "steps")[1]) == 10 and left(found) == 10,
		skin .. ": Which Section an Item Goes To, the name of the card that is gone, finds the callout on both pages, its steps and its line under its heading: " .. heads(P))

	-- Dynamic Sections
	k = find("newest first")
	check(settings() == "recentSection" and heads(P) == "Dynamic Sections" and titles(P) == "Results:|Dynamic Sections" and row(P, "check", "recentSection").info:IsShown(), skin .. ": Recent Items, by the words behind its (i), under the plain card's name: " .. heads(P))
	k = find("starred items get")
	check(settings() == "favSection" and heads(P) == "Dynamic Sections" and row(P, "check", "favSection").info:IsShown(), skin .. ": Favorites, by the words behind its (i): " .. settings())
	k = find("recent items from")
	check(settings() == "recentWindow" and heads(P) == "Recent Items Options" and titles(P) == "Results:|Dynamic Sections", skin .. ": Recent Items From, under Recent Items Options, its card's name: " .. heads(P))
	k = find("last 15 min")
	check(settings() == "recentWindow", skin .. ": by an option's name")
	k = find("doesn't reset it")
	check(settings() == "recentWindow", skin .. ": and by its help")
	k = find("recent items shown")
	check(settings() == "recentMax" and heads(P) == "Recent Items Options", skin .. ": Recent Items Shown, by its name")
	k = find("recent items options")
	check(settings() == "recentMax,recentWindow,splitViewRecentWide" and heads(P) == "Recent Items Options", skin .. ": the card's name finds its rows (by design since 2.0.0-beta18: three): " .. settings())
	k = find("gear sets")
	check(head(P, "Gear Sets") and hasText(P, NO_SETS) and under(P, hasText(P, NO_SETS)) == "Gear Sets", skin .. ": Gear Sets finds its card, as it did when it was a heading")
	k = find("dynamic sections")
	check(heads(P) == "Dynamic Sections|Recent Items Options|Gear Sets" and settings() == "__recentTab,favSection,recentMax,recentSection,recentWindow,splitViewRecentWide" and titles(P) == "Results:|Dynamic Sections", skin .. ": the page's name finds it whole: " .. heads(P))
	n:Set("recentSection", false); M.runTimers()
	k = find("recent items from")
	check(next(k) == nil and not head(P, "Recent Items Options"), skin .. ": with Recent Items off its options are not on the page, so they are not found, as before")
	k = find("dynamic sections")
	check(heads(P) == "Dynamic Sections|Gear Sets" and settings() == "__recentTab,favSection,recentSection", skin .. ": and the page whole is without their card: " .. heads(P))
	n:Set("recentSection", true); M.runTimers()

	-- Custom Sections
	k = find("new section")
	check(button(P, "New Section...") and under(P, button(P, "New Section...")) == "Custom Sections" and titles(P):find("Results:|Custom Sections", 1, true) == 1 and #shown(P, "btn") == 1, skin .. ": New Section..., under the plain card's name, and no other button: " .. heads(P))
	-- (by design since 2.0.0-beta10: sheets are called tabs: the button is "Sections on a Tab..."; the words typed here,
	-- "sections on a sheet", still find it, since "sheet" finds what "tab" finds)
	k = find("sections on a sheet")
	check(button(P, "Sections on a Tab...") and not button(P, "New Section...") and under(P, button(P, "Sections on a Tab...")) == "Custom Sections" and #shown(P, "btn") == 1, skin .. ": Sections on a Tab..., by the name it had")
	k = find("show empty custom")
	check(settings() == "showEmptyPinned,showEmptySections" and under(P, row(P, "check", "showEmptySections")) == "Custom Sections" and under(P, row(P, "check", "showEmptyPinned")) == "Pinned Sections", skin .. ": Show Empty Custom Sections, by its name, and Show Empty Pinned Sections, whose help names it: " .. heads(P))   -- (by design since 2.3.0-beta1: Show Empty Pinned Sections' help names Show Empty Custom Sections, so the search finds it too, on its Pinned Sections card)
	check(#shown(P, "btn") == 0 and heads(P) == "Custom Sections|Pinned Sections" and titles(P) == "Results:|Custom Sections|Sections", skin .. ": alone: the examples' buttons are not drawn with whatever else the page has in the results")   -- (by design since 2.3.0-beta1: Show Empty Pinned Sections' help names Show Empty Custom Sections, so the search finds it too, on its Pinned Sections card)
	k = find("drag items onto them")
	check(settings() == "showEmptyPinned,showEmptySections", skin .. ": and by its help, which Show Empty Pinned Sections shares")   -- (by design since 2.3.0-beta1: Show Empty Pinned Sections' help says the same, drag items onto them)
	k = find("moved items")
	check(#shown(P, "moved") == 1 and under(P, shown(P, "moved")[1]) == "Custom Sections" and not k.showEmptySections, skin .. ": the moved items' row, as before")
	k = find("sections that fill themselves")
	check(heads(P) == "Sections That Fill Themselves" and hasText(P, FILL_TEXTS[1]) and hasText(P, FILL_TEXTS[2]) and button(P, "Cloth") and button(P, "Food and Drink") and under(P, button(P, "Cloth")) == "Sections That Fill Themselves",
		skin .. ": Sections That Fill Themselves, by its name: its texts and the examples under its heading")
	for _, name in ipairs({ "cloth", "herbs" }) do
		k = find(name)
		local cloth, herbs = button(P, "Cloth"), button(P, "Herbs")
		check(next(k) == nil and heads(P) == "Sections That Fill Themselves" and titles(P) == "Results:|Custom Sections" and #shown(P, "btn") == 4 and cloth and herbs and button(P, "Gear to Sell") and button(P, "Food and Drink")
			and under(P, cloth) == "Sections That Fill Themselves" and left(cloth) == 10 and top(cloth) == top(herbs) and left(herbs) == left(cloth) + cloth:GetWidth() + 6 and #shown(P, "text") == 0,
			skin .. ": an example's name (" .. name .. ") finds the row of examples, whole, under its card's name and its page's")
	end
	click(M, button(P, "Food and Drink"))
	check(n.SectionEditor.frame:IsShown() and n.SectionEditor.frame.edit:GetText() == "Food and Drink" and P:Searching(), skin .. ": a button in the results works: it opens the editor filled in")
	click(M, n.SectionEditor.frame.cancel)
	okWords, missed = true, {}
	for _, word in ipairs({ "priority", "order", "first wins", "rules", "junk", "favorites", "moved by hand" }) do
		find(word)
		-- (by design since 2.0.0-beta8: the heading is the callout's, on Custom Sections as on Sections, so the one read is
		-- the one under Custom Sections' name, the last of that name; and under it are its row of steps and its line)
		local h, last
		for _, x in ipairs(shown(P, "head")) do if x.text.text == FINDS then h = x end end
		for _, x in ipairs(shown(P, "text")) do if x.text.text == FINDS_LAST then last = x end end
		local st = shown(P, "steps")
		if not (h and title(P, "Custom Sections") and top(h) > top(title(P, "Custom Sections")) and not (h.info and h.info:IsShown()) and last and top(last) > top(h) and under(P, last) == "How an Item Finds Its Section"
			and st[#st] and top(st[#st]) > top(h) and top(st[#st]) < top(last) and #shown(P, "more") == 0 and #shown(P, "note") == 0) then okWords = false; missed[#missed + 1] = word end
	end
	check(okWords, skin .. ": each of the seven keywords How an Item Finds Its Section's heading had still finds its card, its heading with no (i) " .. table.concat(missed, ", "))
	k = find("priority")
	-- (by design since 2.0.0-beta8: Sections has the callout too, so the word finds it on both pages, each under its
	-- page's name, with the order as steps. It found the one on Custom Sections alone, its order a line of text: "Junk
	-- >  Favorites  >  Moved by hand  >  Your sections, top to bottom  >  Its usual section".)
	check(heads(P) == FINDS .. "|" .. FINDS and titles(P) == "Results:|Sections|Custom Sections" and next(k) == nil and stepsSaid(P) == STEPS .. " / " .. STEPS and #shown(P, "text") == 2
		and #shown(P, "btn") == 0 and top(title(P, "Custom Sections")) < top(shown(P, "head")[2]) and top(title(P, "Sections")) < top(shown(P, "head")[1]) and top(shown(P, "head")[1]) < top(title(P, "Custom Sections")),
		skin .. ": priority, a word only that heading had, finds it and no other card, nor the examples' buttons: " .. heads(P))
	local mine = n.Sections:Create("Professions"); M.runTimers()
	k = find("professions")
	check(#shown(P, "csec") == 1 and shown(P, "csec")[1].id == mine and #shown(P, "csechead") == 1 and under(P, shown(P, "csec")[1]) == "Custom Sections", skin .. ": a section of your own, by its name, with its column's heading")

	-- Global Inv Sections
	k = find("global inv sections")
	-- (in search results the card's first line is the explanation that these settings live outside your profiles, as it
	-- was when the page led with a heading: Shweep's 1.9.0-beta6 request)
	check(settings() == "__globalGrp" and heads(P) == "Global Inv Sections" and titles(P) == "Results:|Global Inv Sections" and hasText(P, GLOBAL_OPENING) and hasText(P, GLOBAL_TEXT) and #shown(P, "text") == 2
		and top(hasText(P, GLOBAL_OPENING)) < top(row(P, "pick", "__globalGrp")) and top(row(P, "pick", "__globalGrp")) < top(hasText(P, GLOBAL_TEXT)),
		skin .. ": Global Inv Sections finds its card whole, under its name, the explanation first: " .. heads(P))
	k = find("by section")
	check(k.grp == "pick" and k.__globalGrp == "pick" and k.keys == "check" and k.reagent == "pick", skin .. ": By Section finds both Open with Sections rows by their option, and the two rows whose help says it")

	-- nothing for a word no row has; and the search over, the page is as it was
	k = find("zzqx")
	check(next(k) == nil and hasText(P, NOTHING) and #shown(P, "toggles") == 0 and #shown(P, "btn") == 0, skin .. ": (a word no setting has finds nothing)")
	P:SetQuery(""); M.runTimers()
	check(not P:Searching() and P.page == "look" and #shown(P, "toggles") == 0 and #shown(P, "pagetitle") == 1, skin .. ": clearing the box is back on the page it started from")
	P:ShowPage("sections"); M.runTimers()
	find("highlight opacity")
	P:SetQuery(""); M.runTimers()
	check(P.page == "sections" and openOnes(P) == "" and keyList(P) == "allCombined,allNoExtraSections,grp,remember,sectionValues" and #shown(P, "more") == 5 and #shown(P, "caption") == 1 and #shown(P, "head") == 0 and titled(n, P, "sections", "Sections"),
		skin .. ": a search from Sections opens nothing: over, the page is folded as before: " .. keyList(P))
	click(M, more(P, "Gear"))
	find("recent items")
	P:SetQuery(""); M.runTimers()
	check(openOnes(P) == "Gear" and row(P, "check", "splitGear") ~= nil and #shown(P, "card") == 2, skin .. ": and a card that was open is still the open one")
	check((n.errors or 0) == 0, skin .. ": no errors")
end

------------------------------------------------------------------------
-- 14. Links to the headings the pages had still land
------------------------------------------------------------------------
for _, skin in ipairs(SKINS) do
	local n, M, P = boot(skin)
	local function go(page, heading)
		P:ShowPage("look"); M.runTimers()
		local ok, y = P:Open(page, heading)
		M.runTimers()
		return ok, y
	end
	-- Sections: the heading the plain card took over, then each folded card by the name it kept
	local cardTop
	for _, h in ipairs({ "Sections", "sections" }) do
		local ok, y = go("sections", h)
		check(ok and y and P.page == "sections" and y == top(plain(P)) and #shown(P, "card") == 1 and openOnes(P) == "", skin .. ": a link to Sections > " .. h .. " lands on the plain card, and opens nothing")
		cardTop = y
	end
	for i, t in ipairs(TITLES) do
		local ok, y = go("sections", t)
		local m = more(P, t)
		check(ok and y and P.page == "sections" and openOnes(P) == t and m and y == top(m) and y > cardTop and y == top(more(P, TITLES[1])) + (i - 1) * 36,
			skin .. ": a link to Sections > " .. t .. " opens that card, only that, and lands on it (the card a link opened before folded): " .. tostring(y))
	end
	-- (by design since 2.0.0-beta8: Which Section an Item Goes To was the first of TITLES, and the loop above opened it as
	-- a card. A link to it still lands: on the callout that took its place, by that name or by the callout's own,
	-- opening nothing, and the card a link opened before stays open, a callout being no card.)
	for _, h in ipairs({ "Which Section an Item Goes To", "How an Item Finds Its Section", "which section an item goes to" }) do
		local ok, y = go("sections", h)
		local nt = note(P, FINDS)
		check(ok and y and P.page == "sections" and openOnes(P) == TITLES[5] and nt and y == top(nt) and y > top(more(P, TITLES[5])) and more(P, "Which Section an Item Goes To") == nil,
			skin .. ": a link to Sections > " .. h .. " lands on the callout How an Item Finds Its Section, and opens no card: " .. tostring(y))
	end
	-- (by design since 2.0.0-beta10: Reagent Bag Slot: the card is "Keys & Reagent Bag Slot", and a link that names it as
	-- it was, "Keys & Reagent Bag", still opens it: the link here is that older name, in small letters. The card it
	-- opens is read by its new name, in this check and the next.)
	local ok, y = go("sections", "keys & reagent bag")
	check(ok and y and openOnes(P) == "Keys & Reagent Bag Slot" and row(P, "pick", "reagent") ~= nil and y == top(more(P, "Keys & Reagent Bag Slot")), skin .. ": the name a card had, in any case, opens it, and its rows are there")
	ok, y = go("sections", "No Such Heading")
	check(ok and y == nil and P.page == "sections" and openOnes(P) == "Keys & Reagent Bag Slot", skin .. ": (a heading the page does not have leaves it at the top, as it was)")
	ok, y = P:Open("sections")
	check(ok and y == nil and P.page == "sections" and row(P, "pick", "grp") ~= nil, skin .. ": and a link to the page alone opens it")
	-- Dynamic Sections
	ok, y = go("dynamic", "Dynamic Sections")
	check(ok and y and P.page == "dynamic" and y == top(plain(P)) and openOnes(P) == "", skin .. ": a link to Dynamic Sections > Dynamic Sections, the heading the page led with, lands on the plain card")
	ok, y = go("dynamic", "Gear Sets")
	check(ok and y and openOnes(P) == "Gear Sets" and y == top(more(P, "Gear Sets")) and hasText(P, NO_SETS), skin .. ": Dynamic Sections > Gear Sets opens that card and lands on it")
	ok, y = go("dynamic", "Recent Items Options")
	check(ok and y and openOnes(P) == "Recent Items Options" and y == top(more(P, "Recent Items Options")) and row(P, "seg", "recentWindow") ~= nil, skin .. ": and the new card by its own name, and Gear Sets folds")
	-- Custom Sections
	ok, y = go("custom", "Custom Sections")
	check(ok and y and P.page == "custom" and y == top(plain(P)) and openOnes(P) == "", skin .. ": a link to Custom Sections > Custom Sections lands on the plain card")
	-- (by design since 2.0.0-beta8: How an Item Finds Its Section is the callout, so the link lands on it and opens
	-- nothing; it opened the More card of that name. And Sections That Fill Themselves is above the callout, where it
	-- was above that card.)
	ok, y = go("custom", "How an Item Finds Its Section")
	check(ok and y and openOnes(P) == "" and note(P, FINDS) and y == top(note(P, FINDS)) and y == top(more(P, "Sections That Fill Themselves")) + 36 and hasText(P, FINDS_LAST), skin .. ": Custom Sections > How an Item Finds Its Section lands on the callout, and opens nothing")
	ok, y = go("custom", "Sections That Fill Themselves")
	check(ok and y and openOnes(P) == "Sections That Fill Themselves" and y == top(more(P, "Sections That Fill Themselves")) and button(P, "Cloth") ~= nil and y < top(note(P, FINDS)),
		skin .. ": and Sections That Fill Themselves by its own name")
	-- Global Inv Sections
	ok, y = go("globalsections", "Global Inv Sections")
	check(ok and y and P.page == "globalsections" and y == top(plain(P)) and row(P, "pick", "__globalGrp") ~= nil, skin .. ": a link to Global Inv Sections > Global Inv Sections lands on its card")
	-- a card a link opened on one page is not opened on another, and the ones opened above are as left
	P:ShowPage("sections"); M.runTimers()
	check(openOnes(P) == "Keys & Reagent Bag Slot", skin .. ": (each page keeps the card a link last opened on it)")   -- (by design since 2.0.0-beta10: Reagent Bag Slot: the card's name)

	-- What's New's older notes that send the player to these pages still open them
	local WN = n.WhatsNew
	P.moreOpen = {}
	local FAMILY = { sections = "Settings > Sections", custom = "Settings > Custom Sections", dynamic = "Settings > Dynamic Sections" }
	local mentions, links, opened, bad = { sections = 0, custom = 0, dynamic = 0 }, { sections = 0, custom = 0, dynamic = 0 }, 0, {}
	for _, e in ipairs(WN.ENTRIES) do
		for _, it in ipairs(e.items or {}) do
			for key, words in pairs(FAMILY) do mentions[key] = mentions[key] + select(2, it:gsub(words:gsub("%p", "%%%0"), "")) end
			for key, heading, text in WN.Linkify(it):gmatch("|Hbagsmith:settings:(%w+):([^|]*)|h([^|]*)|h") do
				if FAMILY[key] then
					links[key] = links[key] + 1
					P.moreOpen = {}; P:ShowPage("general"); M.runTimers()   -- (by design since 2.3.0-beta1: the 2.3 card's note names a card, which a link opens; each link starts with every card folded)
					if WN.OnLink("bagsmith:settings:" .. key .. ":" .. heading) and P.page == key and ((heading == "" and text == FAMILY[key] and openOnes(P) == "") or (heading ~= "" and text == FAMILY[key] .. " > " .. heading and openOnes(P) == heading)) and #shown(P, "pagetitle") == 1 then opened = opened + 1   -- (by design since 2.3.0-beta1: the 2.3 card's note names a card, Settings > Sections > Pinned Sections: its page opens with that card unfolded)
					else bad[#bad + 1] = text end
				end
			end
		end
	end
	check(links.sections >= 5 and links.custom >= 3 and links.dynamic >= 2 and links.sections == mentions.sections and links.custom == mentions.custom and links.dynamic == mentions.dynamic,
		skin .. ": every older note that says Settings > Sections, Settings > Custom Sections or Settings > Dynamic Sections is still a link: " .. links.sections .. ", " .. links.custom .. ", " .. links.dynamic)
	check(opened == links.sections + links.custom + links.dynamic and #bad == 0, skin .. ": and each opens its page, with nothing unfolded but a card it names (" .. table.concat(bad, "; ") .. ")")   -- (by design since 2.3.0-beta1: the 2.3 card's note names a card)
	-- and a note that names a card
	local t = WN.Linkify("Turn it on in Settings > Sections > Consumables. Thanks")
	check(t:find("|Hbagsmith:settings:sections:Consumables|hSettings > Sections > Consumables|h|r. Thanks", 1, true) ~= nil, skin .. ": a note's Settings > Sections > Consumables is a link to that card")
	P:ShowPage("general"); M.runTimers()
	check(WN.OnLink("bagsmith:settings:sections:Consumables") and P.page == "sections" and openOnes(P) == "Consumables" and row(P, "check", "splitCons") ~= nil, skin .. ": and it opens Sections with Consumables unfolded")
	t = WN.Linkify("See Settings > Sections > Keys & Reagent Bag for it.")
	-- (by design since 2.0.0-beta10: Reagent Bag Slot: a note that names the card as it was still opens it, and the card
	-- it opens is named "Keys & Reagent Bag Slot")
	check(t:find("|Hbagsmith:settings:sections:Keys & Reagent Bag|h", 1, true) ~= nil and WN.OnLink("bagsmith:settings:sections:Keys & Reagent Bag") and openOnes(P) == "Keys & Reagent Bag Slot", skin .. ": Settings > Sections > Keys & Reagent Bag, the name the card had, opens Keys & Reagent Bag Slot, and Consumables folds")
	t = WN.Linkify("in Settings > Sections > Custom Sections.")
	P:ShowPage("general"); M.runTimers()
	check(t:find("|Hbagsmith:settings:custom:|hSettings > Sections > Custom Sections|h", 1, true) ~= nil and WN.OnLink("bagsmith:settings:custom:") and P.page == "custom", skin .. ": and Settings > Sections > Custom Sections is the page under Sections")
	t = WN.Linkify("in Settings > Global Inv Sections.")
	check(t:find("|Hbagsmith:settings:globalsections:|h", 1, true) ~= nil and WN.OnLink("bagsmith:settings:globalsections:") and P.page == "globalsections", skin .. ": Settings > Global Inv Sections too")
	check((n.errors or 0) == 0, skin .. ": no errors")
end
