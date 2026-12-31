-- ======== 2.0.0-beta25 (Shweep, 2 Dec): the answer to the third look, at 2.0.0-beta24 ========
-- His word: "yes to all above", then "1. yes" (build this first). The look's findings, each confirmed on the audited
-- build by rerunning its probe (docs: the private repo's audit-2.0.0-beta24 folder), and what this set holds the fix to:
--   BS24-01 (High) beta24 counted requests and answers for each bag, and could be fooled: a flag event naming no bag
--     ended every bag's hold, and a reading that matched an older request let that request's late event end a newer one.
--   BS24-02 (Medium) A setter that couldn't be watched went unnoticed: a request from the game's own menu then held
--     nothing, and nothing said so.
--   BS24-03 (Low) The changelog promised the exact items again; the retry sells marked items (a fresh list), as kept.
-- The rule now, for both menus: the player's last Sell Junk choice for each bag this session. "Ignore": held until the
-- game itself reads "ignored", whatever events come; the player's own "stop ignoring" is the other way out. "Stop
-- ignoring": the game's reading decides. The sale checks stop at the game's own call, C_Container.UseContainerItem.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local FLAG
-- items: { { bag, slot, id, quality }, ... }; quality above 0 is marked. o.before(M): after the mock, before the addon.
local function boot(items, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	_G.MerchantSellAllJunkButton, _G.MerchantFrame = nil, nil
	local marks = {}
	for _, v in ipairs(items) do
		M.put(v[1], v[2], { id = v[3], name = "Fixture " .. v[3], q = v[4], class = 15, subclass = 0, price = 12, count = 1 })
		if v[4] > 0 then marks[v[3]] = true end
	end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = o.skin or "modern", autoSellJunk = o.auto ~= false, debug = o.debug } }, whatsNewSeen = "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {}, junkMarks = marks }
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	if o.before then o.before(M) end
	local n = M.loadAddon("BagSmith")
	FLAG = Enum.BagSlotFlags.ExcludeJunkSell
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	_G.MerchantFrame = CreateFrame("Frame", "MerchantFrame", UIParent); MerchantFrame:Show()
	n:Scan(); M.runTimers()
	for id in pairs(marks) do n.cdb.junkMarks[id] = true end
	M.log = {}
	local sent = {}
	C_Container.UseContainerItem = function(b, s) sent[#sent + 1] = b .. ":" .. s end
	return n, M, sent
end
local function drain(M, k) for _ = 1, k or 8 do M.runTimers() end end
local function show(M) M.fire("MERCHANT_SHOW"); drain(M) end
local function again(M) M.fire("MERCHANT_CLOSED"); M.fire("MERCHANT_SHOW"); drain(M) end
local function said(M, s) for _, l in ipairs(M.log or {}) do if tostring(l):find(s, 1, true) then return true end end return false end
local function lines(M, s) local k = 0; for _, l in ipairs(M.log or {}) do if tostring(l):find(s, 1, true) then k = k + 1 end end return k end
local function protect(M, bag, on)
	if bag == 0 then M.backpackFlags.sellJunk = on and true or nil
	else M.bagFlags[bag] = M.bagFlags[bag] or {}; M.bagFlags[bag][FLAG] = on and true or nil end
end
local function list(t) return table.concat(t, " ") end
-- a setter's watch that can't be installed (the auditor's way: hooksecurefunc refuses that one function)
local function refuse(which)
	return function()
		local hook = hooksecurefunc
		_G.hooksecurefunc = function(a, b, c)
			if a == C_Container and b == which then error("the watch is refused") end
			return hook(a, b, c)
		end
	end
end

------------------------------------------------------------------------
-- 1. BS24-01: no event ends a hold; the game's own reading, or the player's own "stop ignoring", does
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- the auditor's first case: a flag event naming no bag, with both requests still queued
	local n, M, sent = boot({ { 1, 1, 4131, 0 }, { 2, 1, 4132, 0 } }, { skin = skin })
	local J = n.Junk
	C_Container.SetBagSlotFlag(1, FLAG, true); C_Container.SetBagSlotFlag(2, FLAG, true)
	check(J:SaleState(1) == "keep" and J:SaleState(2) == "keep", skin .. ": (two bags asked to ignore Sell Junk: both held)")
	M.fire("BAG_SLOT_FLAGS_UPDATED")
	check(#M.bagAsks == 2 and J:SaleState(1) == "keep" and J:SaleState(2) == "keep", skin .. ": a flag event naming no bag, nothing taken yet: both still held")
	show(M)
	check(#sent == 0, skin .. ": and a vendor sends nothing (" .. list(sent) .. ")")
	M.bagReply(); drain(M)
	check(J:SaleState(1) == "keep" and J:SaleState(2) == "keep" and J:KeptReason(1) == "bagKeeps", skin .. ": taken: kept by the game's word")
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- the auditor's second case: the reading answers an older request before its event; the event then comes
	local n, M, sent = boot({ { 1, 1, 4131, 0 } }, { skin = skin })
	local J = n.Junk
	protect(M, 1, true)
	C_Container.SetBagSlotFlag(1, FLAG, false)
	check(J:SaleState(1) == "keep", skin .. ": (ignored; asked to stop: the game still reads ignored)")
	table.remove(M.bagAsks, 1); protect(M, 1, false)   -- the game takes it, its event not sent yet
	check(J:SaleState(1) == "sell", skin .. ": (the game reads not ignored: it would sell)")
	C_Container.SetBagSlotFlag(1, FLAG, true)
	check(J:SaleState(1) == "keep", skin .. ": (asked to ignore it again: held)")
	M.fire("BAG_SLOT_FLAGS_UPDATED", 1)   -- the older request's event, in order
	check(#M.bagAsks == 1 and J:SaleState(1) == "keep" and J:KeptReason(1) == "bagWaiting", skin .. ": the older request's late event: the newer one still holds")
	show(M)
	check(#sent == 0, skin .. ": and a vendor sends nothing (" .. list(sent) .. ")")
	M.bagReply(); drain(M)
	check(J:SaleState(1) == "keep" and C_Container.GetBagSlotFlag(1, FLAG), skin .. ": taken: kept by the game's word")
end
do   -- answers that come together (one event for several requests), and answers with no event at all
	local n, M, sent = boot({ { 1, 1, 4131, 0 }, { 2, 1, 4132, 0 } })
	local J = n.Junk
	C_Container.SetBagSlotFlag(1, FLAG, true); C_Container.SetBagSlotFlag(1, FLAG, false); C_Container.SetBagSlotFlag(1, FLAG, true)
	M.bagAsks = {}; M.fire("BAG_SLOT_FLAGS_UPDATED", 1)   -- one event, nothing taken (the reading stays not ignored)
	check(J:SaleState(1) == "keep", "on, off, on, one event and the game still reads not ignored: held (the last choice was ignore)")
	C_Container.SetBagSlotFlag(2, FLAG, true)
	protect(M, 2, true)   -- taken with no event
	check(J:SaleState(2) == "keep" and J:KeptReason(2) == "bagKeeps", "bag 2 taken with no event: kept by the game's word")
	show(M)
	check(#sent == 0, "a vendor: nothing sent from either (" .. list(sent) .. ")")
end
do   -- events for another bag, or another of the bag's choices, free nothing
	local n, M, sent = boot({ { 1, 1, 4131, 0 } })
	local J = n.Junk
	C_Container.SetBagSlotFlag(1, FLAG, true)
	C_Container.SetBagSlotFlag(2, Enum.BagSlotFlags.ClassJunk, true); C_Container.SetBagSlotFlag(1, Enum.BagSlotFlags.ClassJunk, true)
	M.fire("BAG_SLOT_FLAGS_UPDATED", 2); M.fire("BAG_SLOT_FLAGS_UPDATED", 1); M.fire("BAG_SLOT_FLAGS_UPDATED", 1)
	check(J:SaleState(1) == "keep", "events for bag 2 and for bag 1's other choices: bag 1 still held")
end
do   -- turned down: held until the player turns it off, from either menu
	for _, way in ipairs({ "the game's own menu", "BagSmith's menu" }) do
		local n, M, sent = boot({ { 1, 1, 4131, 0 } })
		local J, BS = n.Junk, n.BagSorting
		C_Container.SetBagSlotFlag(1, FLAG, true)
		M.bagReply(function() return true end); drain(M); M.elapse(); drain(M)
		show(M)
		check(#sent == 0 and J:SaleState(1) == "keep", way .. ": the game turns the request down: still held, nothing sent")
		check(BS:Has(1, "sellJunk") == true, way .. ": and BagSmith's menu shows it ticked, past its own wait")
		check(said(M, "Kept 1 item out of the sale: 1 item in a bag still being set to ignore Sell Junk."), way .. ": the Kept line says why")
		check(said(M, J.HOLD_HINT), way .. ": and how to sell from it anyway")
		if way == "BagSmith's menu" then BS:Set(1, "sellJunk", false) else C_Container.SetBagSlotFlag(1, FLAG, false) end
		check(J:SaleState(1) == "sell", way .. ": the player turns it off: it sells by the game's reading")
		again(M)
		check(#sent == 1 and sent[1] == "1:1", way .. ": and the next vendor sells it (" .. list(sent) .. ")")
	end
end
do   -- the ordinary way: asked, answered in order, and back again
	local n, M, sent = boot({ { 1, 1, 4131, 0 } })
	local J = n.Junk
	C_Container.SetBagSlotFlag(1, FLAG, true); M.bagReply(); drain(M)
	check(J:SaleState(1) == "keep" and J:KeptReason(1) == "bagKeeps", "ignore, taken: kept")
	C_Container.SetBagSlotFlag(1, FLAG, false)
	check(J:SaleState(1) == "keep", "stop ignoring, not taken yet: the game still reads ignored, kept")
	M.bagReply(); drain(M)
	check(J:SaleState(1) == "sell" and J.asks[1] == nil, "taken: it sells, and nothing is remembered")
	show(M)
	check(#sent == 1, "and a vendor sells it")
end
do   -- a bag nobody asked about still sells while another is held
	local n, M, sent = boot({ { 1, 1, 4131, 0 }, { 2, 1, 4132, 0 } })
	C_Container.SetBagSlotFlag(1, FLAG, true)
	show(M)
	check(#sent == 1 and sent[1] == "2:1", "bag 1 held, bag 2 not asked about: only bag 2's junk sent (" .. list(sent) .. ")")
end
do   -- ignored, then off and on quickly: once the "off" is taken, the "on" not yet, the bag is held
	local n, M, sent = boot({ { 1, 1, 4131, 0 } })
	local J = n.Junk
	protect(M, 1, true)
	C_Container.SetBagSlotFlag(1, FLAG, false); C_Container.SetBagSlotFlag(1, FLAG, true)
	M.bagReply(nil, 1); drain(M)
	check(not C_Container.GetBagSlotFlag(1, FLAG) and J:SaleState(1) == "keep", "the off taken, the on not yet: held (the last choice was ignore)")
	show(M)
	check(#sent == 0, "and nothing sent")
end
do   -- both menus follow the one rule: on then off, unanswered, sells as the game reads
	for _, way in ipairs({ "the game's own menu", "BagSmith's menu" }) do
		local n, M, sent = boot({ { 1, 1, 4131, 0 } })
		if way == "BagSmith's menu" then n.BagSorting:Set(1, "sellJunk", true); n.BagSorting:Set(1, "sellJunk", false)
		else C_Container.SetBagSlotFlag(1, FLAG, true); C_Container.SetBagSlotFlag(1, FLAG, false) end
		show(M)
		check(#sent == 1 and n.Junk:SaleState(1) == "sell", way .. ": on then off, unanswered, the game reads not ignored: the last choice wins, it sells")
	end
end
do   -- the hint is said once a session, and only for a bag still being set
	local n, M, sent = boot({ { 1, 1, 4131, 0 }, { 2, 1, 4132, 0 } })
	protect(M, 2, true)
	show(M)
	check(said(M, "1 item in a bag that ignores Sell Junk") and not said(M, n.Junk.HOLD_HINT), "a bag the game says it ignores: kept, and no hint")
	M.log = {}
	C_Container.SetBagSlotFlag(1, FLAG, true)
	again(M); again(M)
	check(lines(M, "Kept 2 items out of the sale") == 2 and lines(M, n.Junk.HOLD_HINT) == 1, "two vendors with bag 1 still being set: the Kept line each time, the hint once")
end

------------------------------------------------------------------------
-- 2. BS24-02: a setter that can't be watched is said, and automatic selling leaves that kind of bag alone
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- the auditor's case: the bags' setter can't be watched, the backpack's can
	local n, M, sent = boot({ { 1, 1, 4131, 2 }, { 0, 1, 4130, 0 } }, { skin = skin, before = refuse("SetBagSlotFlag") })
	local J = n.Junk
	check(J.hookedFlags == false and J.watchBags == false and J.watchPack == true, skin .. ": (the bags' setter not watched, the backpack's watched)")
	C_Container.SetBagSlotFlag(1, FLAG, true)   -- the game's own menu, unseen
	check(#M.bagAsks == 1 and J.asks[1] == nil, skin .. ": (a request from the game's own menu goes unseen)")
	show(M)
	check(#sent == 1 and sent[1] == "0:1", skin .. ": automatic selling leaves bag 1 alone and sells the backpack's junk (" .. list(sent) .. ")")
	check(said(M, "1 item in a bag whose Sell Junk changes BagSmith can't see"), skin .. ": the Kept line says why")
	check(said(M, J.UNWATCHED), skin .. ": and the line about it")
	J:SellMarked(true); drain(M)
	check(sent[#sent] == "1:1", skin .. ": the pouch still sells bag 1's marked item, by the game's reading (" .. list(sent) .. ")")
	check(lines(M, J.UNWATCHED) == 1, skin .. ": the line said once")
end
do   -- the backpack's setter can't be watched, the bags' can
	local n, M, sent = boot({ { 0, 1, 4130, 0 }, { 1, 1, 4131, 0 } }, { before = refuse("SetBackpackSellJunkDisabled") })
	local J = n.Junk
	check(J.watchPack == false and J.watchBags == true, "(the backpack's setter not watched, the bags' watched)")
	C_Container.SetBagSlotFlag(1, FLAG, true)
	show(M)
	check(#sent == 0 and said(M, "whose Sell Junk changes BagSmith can't see") and said(M, "still being set to ignore Sell Junk"),
		"the backpack left alone for that reason, bag 1 held by its request (" .. list(sent) .. ")")
end
do   -- BagSmith's own menu still counts where the setter can't be watched
	local n, M, sent = boot({ { 1, 1, 4131, 2 } }, { auto = false, before = refuse("SetBagSlotFlag") })
	n.BagSorting:Set(1, "sellJunk", true)
	n.Junk:SellMarked(true); drain(M)
	check(#sent == 0 and n.Junk.asks[1] == true, "the bags' setter not watched, BagSmith's menu asks to ignore bag 1: held all the same")
end
do   -- a client without a setter has nothing to miss: automatic selling as usual
	local n, M, sent = boot({ { 1, 1, 4131, 0 } }, { before = function() C_Container.SetBagSlotFlag = nil end })
	check(n.Junk.watchBags == true and n.Junk.hookedFlags == nil, "(no setter for the bags: nothing to watch)")
	show(M)
	check(#sent == 1 and not said(M, n.Junk.UNWATCHED), "automatic selling as usual, and nothing said")
end
do   -- the bags' setter there but not watched, and no Sell Junk choice for the bags on this client: they sell as in 1.12.3
	local n, M, sent = boot({ { 1, 1, 4131, 0 } }, { before = refuse("SetBagSlotFlag") })
	C_Container.GetBagSlotFlag = nil; Enum.BagSlotFlags.ExcludeJunkSell = nil
	check(n.Junk.watchBags == false and not n.Junk:ClientHasIgnoreSellJunk(1), "(the bags' setter not watched; no getter and no flag for the bags)")
	show(M)
	check(#sent == 1 and not said(M, "can't see"), "no such choice for the bags: automatic selling as in 1.12.3, nothing kept or said")
	Enum.BagSlotFlags.ExcludeJunkSell = 64
end
do   -- every setter watched: nothing said
	local n, M, sent = boot({ { 1, 1, 4131, 0 } })
	show(M)
	check(#sent == 1 and n.Junk.watchBags and n.Junk.watchPack and not said(M, n.Junk.UNWATCHED), "both watched: it sells, and the line isn't said")
end

------------------------------------------------------------------------
-- 3. The trace for the native check: with /bs debug on, each request and each flag event, with the game's reading
------------------------------------------------------------------------
do
	local n, M, sent = boot({ { 1, 1, 4131, 0 } }, { debug = true })
	C_Container.SetBagSlotFlag(1, FLAG, true)
	check(said(M, "Sell Junk request (a bag's setter): bag 1, ignore true; the game reads false"), "a request is traced with the game's reading then")
	M.bagReply(); drain(M)
	check(said(M, "BAG_SLOT_FLAGS_UPDATED (1): bag 1 reads true"), "and the event, with what the game reads after it")
	M.fire("BAG_SLOT_FLAGS_UPDATED")
	check(said(M, "BAG_SLOT_FLAGS_UPDATED (nil): bag 1 reads true"), "an event naming no bag too")
	C_Container.SetBackpackSellJunkDisabled(true)
	check(said(M, "Sell Junk request (the backpack's setter): bag 0, ignore true; the game reads true"), "and the backpack's")
	local n2, M2 = boot({ { 1, 1, 4131, 0 } })
	C_Container.SetBagSlotFlag(1, FLAG, true); M2.bagReply(); drain(M2)
	check(not said(M2, "Sell Junk request") and not said(M2, "BAG_SLOT_FLAGS_UPDATED"), "with /bs debug off, nothing")
end

------------------------------------------------------------------------
-- 4. BS24-03 and the words
------------------------------------------------------------------------
do
	local log = slurp("BagSmith/CHANGELOG.md")
	-- (by design since 1.12.4 was merged back into the 2.0 line, 2 Dec: its section follows 2.0.0's; this read to 1.12.3's)
	local sec = (log:match("## 2%.0%.0\n(.-)\n## 1%.12%.4") or ""):gsub("\n  ", " ")
	check(sec:find("\n- Sell Marked (the pouch on the vendor window): when a sale of your marked items doesn't finish, clicking it sells marked items only. It used to sell grey items you hadn't marked too.\n", 1, true) ~= nil,
		"the changelog says the retry sells marked items only (it said \"tries just those items again\")")
	local n = boot({})
	local W = n.Why
	check(W.LABEL.bagUnwatched == "In a bag whose Sell Junk changes BagSmith can't see" and W.NOUN.bagUnwatched[1] == "%d item in a bag whose Sell Junk changes BagSmith can't see"
		and W.NOUN.bagUnwatched[2] == "%d items in bags whose Sell Junk changes BagSmith can't see", "the words for a bag BagSmith can't watch")
	local at = {}
	for i, c in ipairs(W.ORDER) do at[c] = i end
	check(at.bagUnwatched == at.bagUnread + 1, "after a bag that couldn't be read")
	check(n.Junk.HOLD_HINT == "The game hasn't confirmed that change yet. To sell from that bag anyway, uncheck Sell Junk under Ignore this bag in its menu."   -- (by design since 2.3.0-beta1: the plain-words pass, batch 5 #8 and audit #14)
		and n.Junk.UNWATCHED == "BagSmith can't see when your bags' Sell Junk settings change, so it won't sell from those bags automatically. The pouch still sells, using the game's current settings.",   -- (by design since 2.3.0-beta1: the plain-words pass, batch 2 #16)
		"the two lines, as shown to Shweep")
	for _, s in ipairs({ n.Junk.HOLD_HINT, n.Junk.UNWATCHED, W.LABEL.bagUnwatched }) do
		check(not s:find("\226\128\148") and not s:find("\226\128\147"), "no dashes: " .. s)
	end
end

------------------------------------------------------------------------
-- 5. The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("## Version: ([^\r\n]+)")
local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
check((beta and beta >= 25) or final, "the TOC is at 2.0.0-beta25 or later (the exact version is pinned in tests/run.lua)")
