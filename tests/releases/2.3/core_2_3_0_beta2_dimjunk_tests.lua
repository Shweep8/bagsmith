-- ======== 2.3.0-beta2: Dim Junk as four cards (Shweep, 5 Dec) ========
-- His word on beta1's Dim Junk Look: "new junk image cards are rather confusing to understand what the focus of the
-- decision is". Of two ways shown him, "option B and instead of the checkbox just have 4 side by side. also maybe this
-- is one time we use a sample Junk item ID: 134321"; and on whether that was an item or an icon, "just pick any
-- colorful icon that looks like junk". So in Settings > Item Icons > Icon Size & Dimming:
-- 1. one row, Dim Junk, of four picture cards, Off, Sepia, Grayscale, Black and White, in place of the Dim Junk switch
--    and the Dim Junk Look row under it; stored as before (dimJunk and dimJunkLook), so no one's choice changes;
-- 2. each card one larger item in that look: a junk icon, a red creature organ (the first of three junk icons the game
--    has, by GetFileIDFromPath; a plain stock icon if it has none, or can't say),
--    greyed, tinted and faded with the bags' own calls and the look's own numbers (J.LOOKS), Off in its own colors,
--    with the junk coin on its top left corner as the bags draw it;
-- 3. the help under the row follows the card; a search finds it; it wears 2.3's NEW tag; both skins, no errors.
-- Every other picture is drawn as before: a card that showed one of these and then shows another drawing has no
-- greyed or faded piece left.

local ORGAN, EYE, CLAW = "Interface\\Icons\\INV_Misc_Organ_03", "Interface\\Icons\\INV_Misc_Eye_01", "Interface\\Icons\\INV_Misc_MonsterClaw_04"
-- the game's files, as GetFileIDFromPath knows them (the mock has no such call: this set's client has the three)
local HAS = { [ORGAN] = 136168, [EYE] = 133884, [CLAW] = 134296 }
local function fileIDs(has) _G.GetFileIDFromPath = function(path) return has[path] end end
local function boot(skin, profile)
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	M.put(0, 2, { id = 5571, name = "Broken Fang", q = 0, count = 1, class = 15, subclass = 0, price = 5 })
	local p = { skin = skin }
	for k, v in pairs(profile or {}) do p[k] = v end
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = p }, whatsNewSeen = "2.3.0" }
	_G.BagSmithWhatsNew = nil
	fileIDs(HAS)
	local n = M.loadAddon("BagSmith")
	n.version = "2.3.0-beta2"
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	return n, M, n.SettingsPanel
end
local function frames(M, k) for _ = 1, k or 4 do M.tick(); M.runTimers() end end
local function shown(P, pool) local t = {}; for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() then t[#t + 1] = w end end; return t end
local function row(P, pool, key) for _, w in ipairs(P.pools[pool] or {}) do if w:IsShown() and w.key == key then return w end end end
local function more(P, title) for _, w in ipairs(P.pools.more or {}) do if w:IsShown() and w.title == title then return w end end end
local function click(M, w) w:GetScript("OnClick")(w); M.runTimers() end
local function card(P, value) local r = row(P, "pick", "__dimJunk"); for _, c in ipairs(r and r.cards or {}) do if c:IsShown() and c.value == value then return c end end end
local function cardNames(r)
	local names = {}
	for _, c in ipairs(r and r.cards or {}) do if c:IsShown() then names[#names + 1] = c.label.text .. (c.active and "*" or "") end end
	return table.concat(names, "|")
end
local POOLS = { "check", "seg", "pick", "step", "color", "dropdown" }
local function keysShown(P)
	local t = {}
	for _, pool in ipairs(POOLS) do for _, w in ipairs(shown(P, pool)) do t[w.key] = pool end end
	return t
end
local function count(t) local k = 0; for _ in pairs(t) do k = k + 1 end; return k end
-- a card's piece by its tone ("item", "coin"), among those it shows
local function piece(c, tone) for i = 1, c.drawn or 0 do local t = c.px[i]; if t:IsShown() and t.tone == tone then return t end end end
local function near(a, b) return math.abs((a or -1) - (b or -2)) < 1e-6 end
local function openCard(n, M, P)
	P:Show(); M.runTimers()
	P:ShowPage("icons"); M.runTimers()   -- (by design since 2.3.0-beta4: Dim Junk is under At a Glance on Item Icons, nothing folded; since 2.3.0-beta3 it was in the card Junk & Unusable Items)
	return row(P, "pick", "__dimJunk")
end
local function junkButton(n)
	for _, b in ipairs(n.Buttons.all) do if b.secure and b.rec and not b.rec.empty and n.Junk:IsJunk(b.rec) and b:IsVisible() then return b end end
end
local LOOKS = { "sepia", "gray", "bw" }
local HELP = { off = "Junk looks like the rest of your items.",
	sepia = "Junk turns grey with a warm brown tint, the way BagSmith has always dimmed it.",
	gray = "Junk turns a plain grey, as dark as Sepia without the brown.",
	bw = "Junk loses its color but keeps its brightness." }
local STOCK = "Interface\\Icons\\INV_Chest_Cloth_17"

for _, skin in ipairs({ "modern", "classic" }) do
	------------------------------------------------------------------------
	-- 1. One row of four cards, in place of the switch and Dim Junk Look
	------------------------------------------------------------------------
	local n, M, P = boot(skin)
	ToggleAllBags(); frames(M)
	local r = openCard(n, M, P)
	local k = keysShown(P)
	check(r and r.text.text == "Dim Junk" and cardNames(r) == "Off*|Sepia|Grayscale|Black and White", skin .. ": Dim Junk is four cards, Off, Sepia, Grayscale, Black and White, Off in use on a fresh profile: " .. cardNames(r))
	check(not k.dimJunk and not k.dimJunkLook and k.__dimJunk == "pick" and P.ROWS.dimJunkLook == nil and P.ROWS.dimJunk.key == "__dimJunk", skin .. ": no Dim Junk switch and no Dim Junk Look row any more: one picture row")
	-- (by design since 2.3.0-beta4: the page's other rows are At a Glance's and Icon Size on its card above; Unusable Items
	-- is two picture cards)
	check(k.iconSize == "step" and k.unusableOverlay == "pick" and k.unusableOverlayOpacity == "step" and k.border == "pick" and k.questFrame == "pick" and k.borderWeight == "pick" and count(k) == 7,
		skin .. ": the page's other rows: Icon Size, and At a Glance's: Rarity Frames, Quest Item Frame, Unusable Items, its Opacity, Icon Frame Weight")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards; Dim Junk is on Junk & Unusable Items)
	local c1, c2, c3, c4 = r.cards[1], r.cards[2], r.cards[3], r.cards[4]
	check(c1.points[1][5] == c2.points[1][5] and c2.points[1][5] == c4.points[1][5] and c1.points[1][4] < c2.points[1][4] and c2.points[1][4] < c3.points[1][4] and c3.points[1][4] < c4.points[1][4]
		and c1:GetWidth() == c4:GetWidth() and c1.drawn == c4.drawn and c1.drawn == (skin == "classic" and 3 or 6), skin .. ": side by side, the same size, each one drawing (the item, its frame, the coin)")   -- (by design since 2.3.0-beta3: the item in the bags' frame for a grey item, Classic's one piece of art or Modern's four edges)
	check(r.help:IsShown() and r.help.text == HELP.off, skin .. ": its help says what Off means: " .. tostring(r.help.text))
	-- (by design since 2.3.0-beta4: no folded card, so no card's line; the row itself shows Off in use)
	check(#shown(P, "more") == 0 and cardNames(r):find("Off*", 1, true) == 1, skin .. ": nothing folded, Off in use: junk not dimmed")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards; Dim Junk is on Junk & Unusable Items)

	------------------------------------------------------------------------
	-- 2. Stored as before: Off is dimJunk false, a look is dimJunk true and that look
	------------------------------------------------------------------------
	for _, look in ipairs(LOOKS) do
		click(M, card(P, look)); frames(M)
		r = row(P, "pick", "__dimJunk")
		local b, L = junkButton(n), n.Junk.LOOKS[look]
		local cr, cb
		if b then cr, _, cb = b.icon:GetVertexColor() end
		check(n.db.dimJunk == true and n.db.dimJunkLook == look and card(P, look).active and not card(P, "off").active, skin .. ": " .. look .. ": Dim Junk on, in that look, its card in use: " .. cardNames(r))
		check(r.help.text == HELP[look], skin .. ": " .. look .. ": the help follows the card: " .. tostring(r.help.text))
		check(b and b.dimmedJunk and b.icon.desaturated and near(cr, L.tint[1]) and near(cb, L.tint[3]) and near(b.icon:GetAlpha(), L.alpha), skin .. ": " .. look .. ": junk in the bags dimmed in that look")
		check(cardNames(r):find(P.JUNK_LOOK_NAMES[look] .. "*", 1, true) ~= nil, skin .. ": " .. look .. ": the row shows that look in use: " .. cardNames(r))   -- (by design since 2.3.0-beta4: no folded card's line to read)   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards; Dim Junk is on Junk & Unusable Items)
	end
	click(M, card(P, "off")); frames(M)
	r = row(P, "pick", "__dimJunk")
	local b = junkButton(n)
	check(n.db.dimJunk == false and n.db.dimJunkLook == "bw" and cardNames(r) == "Off*|Sepia|Grayscale|Black and White" and r.help.text == HELP.off, skin .. ": Off: Dim Junk off, the look kept for next time")
	check(b and not b.dimmedJunk and not b.icon.desaturated and b.icon:GetAlpha() == 1, skin .. ": and junk in the bags in its own colors")
	click(M, card(P, "sepia")); frames(M)
	check(n.db.dimJunk == true and n.db.dimJunkLook == "sepia", skin .. ": and back on, from Off to Sepia")
	-- the switch turned off elsewhere (a profile, a reset): Off shows, whatever look is kept
	n:Set("dimJunkLook", "gray"); n:Set("dimJunk", false); M.runTimers()
	check(cardNames(row(P, "pick", "__dimJunk")) == "Off*|Sepia|Grayscale|Black and White" and P.DimJunkChoice(n.db) == "off" and P.RowValue("dimJunk") == "Off", skin .. ": Dim Junk off shows Off, whatever the look kept")
	n:Set("dimJunk", true); M.runTimers()
	check(cardNames(row(P, "pick", "__dimJunk")) == "Off|Sepia|Grayscale*|Black and White" and P.RowValue("dimJunk") == "Grayscale", skin .. ": on again, its look")
	-- a value that is no card changes nothing
	check(n:Set("__dimJunk", "sparkle") == false and n.db.dimJunk == true and n.db.dimJunkLook == "gray", skin .. ": a choice that is none of the four changes nothing")
	check((n.errors or 0) == 0, skin .. ": no errors")

	-- nobody's choice changes on update: saved as beta1 (or any version before) left it
	for _, saved in ipairs({ { false, "sepia", "Off" }, { true, "sepia", "Sepia" }, { true, "gray", "Grayscale" }, { true, "bw", "Black and White" }, { false, "bw", "Off" } }) do
		local n2, M2, P2 = boot(skin, { dimJunk = saved[1], dimJunkLook = saved[2] })
		local r2 = openCard(n2, M2, P2)
		local active
		for _, c in ipairs(r2 and r2.cards or {}) do if c:IsShown() and c.active then active = c.label.text end end
		check(active == saved[3] and n2.db.dimJunk == saved[1] and n2.db.dimJunkLook == saved[2], skin .. ": saved Dim Junk " .. tostring(saved[1]) .. ", look " .. saved[2] .. ": shows " .. tostring(active) .. ", and nothing saved changed")
	end

	------------------------------------------------------------------------
	-- 3. Each card: the junk icon in that look, as the bags dim it, with the junk coin
	------------------------------------------------------------------------
	n, M, P = boot(skin, { dimJunk = true })
	ToggleAllBags(); frames(M)
	r = openCard(n, M, P)
	local bag = junkButton(n)
	for _, opt in ipairs({ "off", "sepia", "gray", "bw" }) do
		local c = card(P, opt)
		local it, coin = c and piece(c, "item"), c and piece(c, "coin")
		local L = n.Junk.LOOKS[opt]
		if opt == "off" then
			check(it and it.texture == ORGAN and it.desaturated == false and it.color[1] == 1 and it.color[2] == 1 and it.color[3] == 1 and it:GetAlpha() == 1,
				skin .. ": Off: the item in its own colors, untouched")
		else
			check(it and it.texture == ORGAN and it.desaturated == true and it.color[1] == L.tint[1] and it.color[2] == L.tint[2] and it.color[3] == L.tint[3] and it:GetAlpha() == L.alpha,
				skin .. ": " .. opt .. ": the item greyed, tinted and faded exactly as J.LOOKS." .. opt .. " says")
			-- the same calls on the same numbers as a junk icon in the bags, in this look
			n:Set("dimJunkLook", opt); frames(M)
			bag = junkButton(n)
			local br, bg, bb = bag.icon:GetVertexColor()
			c = card(P, opt); it = piece(c, "item"); coin = piece(c, "coin")
			check(bag and bag.icon.desaturated == it.desaturated and br == it.color[1] and bg == it.color[2] and bb == it.color[3] and bag.icon:GetAlpha() == it:GetAlpha(),
				skin .. ": " .. opt .. ": the card's item is what the bags show for junk in this look")
		end
		-- the drawing's scale on this card (a 120 by 56 drawing fitted to its canvas)
		local s = math.min(c.canvas:GetWidth() / 120, c.canvas:GetHeight() / 56)
		local crop = skin == "classic" and 0.07 or 0.08   -- (by design since 2.3.0-beta3: cropped as the bags crop an icon in the skin shown)
		check(it and it.texCoord and it.texCoord[1] == crop and it.texCoord[2] == 1 - crop and near(it.w, 48 * s) and near(it.h, 48 * s) and it.w > bag.icon:GetWidth(),
			skin .. ": " .. opt .. ": one item, larger than in the bags (" .. tostring(it and it.w) .. "), its edge trimmed as the bags trim an icon's")
		-- the junk coin: the bags' art, J.COIN_SCALE of the icon, on its top left corner, over it, in its own colors
		local size = math.floor(48 * n.Junk.COIN_SCALE + 0.5) * s
		local ip, cp = it and it.points[1], coin and coin.points[1]
		check(coin and bag and coin.texture == bag.junkCoin.texture and coin.atlas == bag.junkCoin.atlas and near(coin.w, size) and near(coin.h, size),
			skin .. ": " .. opt .. ": the junk coin, the bags' own art, at the share of the icon the bags give it (" .. tostring(coin and coin.w) .. ")")
		check(ip and cp and near(cp[4], ip[4] + s) and near(cp[5], ip[5] - s) and (coin.sublayer or 0) > (it.sublayer or 0) and coin.desaturated == false and coin.color[1] == 1 and coin:GetAlpha() == 1,
			skin .. ": " .. opt .. ": on the item's top left corner, over it, in its own colors")
	end
	check(n.Junk.COIN_SCALE == 0.45 and bag.junkCoin.w == math.max(10, math.floor(bag.icon:GetWidth() * 0.45 + 0.5)), skin .. ": the bags size their coin by the same share")
	-- the coin's art from the game, where it has the atlas
	local getInfo = C_Texture.GetAtlasInfo
	C_Texture.GetAtlasInfo = function(name) if name == "bags-junkcoin" then return { width = 24 } end return getInfo(name) end
	P:Refresh(); M.runTimers()
	local coin = piece(card(P, "gray"), "coin")
	check(coin and coin.atlas == "bags-junkcoin", skin .. ": where the game has the junk coin's atlas, the card's coin is it")
	C_Texture.GetAtlasInfo = getInfo

	-- the icon: the first junk icon the game has, never nothing
	check(P.DIM_JUNK_ICONS[1] == ORGAN and P.DIM_JUNK_ICONS[2] == EYE and P.DIM_JUNK_ICONS[3] == CLAW and P.DIM_JUNK_STOCK == STOCK, skin .. ": a red organ, then an eye, then a claw, then the stock icon")
	check(P.DimJunkIcon() == ORGAN, skin .. ": the game has the organ: the organ")
	fileIDs({ [EYE] = 1, [CLAW] = 2 })
	check(P.DimJunkIcon() == EYE, skin .. ": no organ: the eye")
	fileIDs({ [CLAW] = 2 })
	check(P.DimJunkIcon() == CLAW, skin .. ": only the claw: the claw")
	fileIDs({ [ORGAN] = 0 })
	check(P.DimJunkIcon() == STOCK, skin .. ": none of them (a 0 is no file): the stock icon")
	_G.GetFileIDFromPath = function() error("no such call") end
	check(P.DimJunkIcon() == STOCK, skin .. ": a call that errors: the stock icon")
	_G.GetFileIDFromPath = nil
	check(P.DimJunkIcon() == STOCK, skin .. ": a client that can't say: the stock icon")
	P:Refresh(); M.runTimers()
	check(piece(card(P, "sepia"), "item").texture == STOCK, skin .. ": and the cards draw it")
	fileIDs(HAS)
	P:Refresh(); M.runTimers()
	check(piece(card(P, "sepia"), "item").texture == ORGAN, skin .. ": the organ again once the game has it")

	-- every other picture as before: a card that drew Dim Junk, given another drawing, has no greyed or faded piece left
	local cards = {}
	for _, opt in ipairs({ "off", "sepia", "gray", "bw" }) do cards[#cards + 1] = card(P, opt) end
	local spec = P.PICTURES.border.all()
	local plain = true
	for _, c in ipairs(cards) do
		P.DrawPicture(c, spec, 120, 56)
		for i = 1, c.drawn do
			local t = c.px[i]
			if t.desaturated or t:GetAlpha() ~= 1 or t.art or t.texture ~= "Interface\\Buttons\\WHITE8X8" or not t.texCoord or t.texCoord[1] ~= 0 or t.texCoord[2] ~= 1 then plain = false end
		end
	end
	check(plain and cards[1].drawn == #spec, skin .. ": a card that showed Dim Junk, drawn again with Rarity Frames' All, is plain pieces in their tones")
	P:Refresh(); M.runTimers()
	check(piece(card(P, "bw"), "item").desaturated == true, skin .. ": (and Dim Junk drawn again is itself again)")

	------------------------------------------------------------------------
	-- 4. Search, and 2.3's NEW tag
	------------------------------------------------------------------------
	local function find(q) P:SetQuery(q); M.runTimers(); return keysShown(P) end
	k = find("dim junk")
	-- (by design since 2.3.0-beta4: a search for a row finds that row: Dim Junk, alone)
	check(k.__dimJunk == "pick" and not k.iconSize and count(k) == 1, skin .. ": dim junk finds Dim Junk, alone")   -- (by design since 2.3.0-beta3: Icon Size & Dimming is two cards; Dim Junk is on Junk & Unusable Items)
	local missed = {}
	for _, word in ipairs({ "look", "color", "sepia", "grayscale", "greyscale", "gray", "grey", "black", "white", "black and white" }) do
		if not find(word).__dimJunk then missed[#missed + 1] = word end
	end
	check(#missed == 0, skin .. ": its keywords and choices find it (missed: " .. table.concat(missed, ", ") .. ")")
	r = row(P, "pick", "__dimJunk")
	check(r and #r.cards >= 4 and r.cards[4]:IsShown() and piece(r.cards[2], "item") ~= nil, skin .. ": found, it is its four cards and their pictures")
	k = find("new")
	check(k.__dimJunk == nil and k.showEmptyPinned == nil, skin .. ": new no longer finds it: it was 2.3's")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; 2.4's no longer carries 2.3's)
	P:SetQuery(""); M.runTimers()
	check(P.NEW.release ~= "2.3" and P.NEW.keys.__dimJunk == nil and P.NEW.keys.dimJunkLook == nil and P.NEW.heads["icons/Junk & Unusable Items"] == nil and not P.NEW.pages.iconcorners and not P.NEW.pages.specialbags, skin .. ": Dim Junk and Item Icons' two pages were NEW in 2.3; 2.4's list does not carry them")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; 2.4's no longer carries 2.3's)   -- (by design since 2.5.0-beta18: each release's NEW list replaces the last; it is 2.5's now, Teozard's two settings)   -- (by design since 2.7.1-beta2: the list is a later release's now, 2.7's; written as "no longer this release's" so the next release's list needs no change here)
	check(not P:IsNew("keys", "__dimJunk") and not P:InRelease("keys", "__dimJunk"), skin .. ": no longer new")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; 2.4's no longer carries 2.3's)
	r = openCard(n, M, P)
	check(r and not (r.newTag and r.newTag:IsShown()), skin .. ": the row wears no NEW tag")   -- (by design since 2.4.0-beta1: each release's NEW list replaces the last; 2.4's no longer carries 2.3's)
	check((n.errors or 0) == 0, skin .. ": no errors")
end
