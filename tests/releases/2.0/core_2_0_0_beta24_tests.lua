-- ======== 2.0.0-beta24 (Shweep, 2 Dec): the answer to the re-audit of 2.0.0-beta23 ========
-- His word: "build all": the re-audit's four findings, each confirmed on the audited build by rerunning its probes
-- (docs: the private repo's audit-2.0.0-beta23 folder), and the three options he took for its two boundaries:
--   BS23-03 (Medium) After a marked-items sale that didn't finish, the pouch said Sell Marked Items and sold greys too.
--   BS23-02 (Low) The pouch didn't follow a bag's Sell Junk setting until something else redrew it.
--   BS23-01 (Low) An item held back at the last moment was held silently.
--   BS20-05 residual (Low) An icon pass the game stopped with an error said it was whole.
--   A. Automatic junk selling waits for the restart when an update has not been fully read.
--   B. A request to ignore a bag made in the game's own bag menu counts at once.
--   C. A bag's junk is held until the game answers a request to ignore it, however late (no two-second end).
-- The sale checks stop at the game's own call, C_Container.UseContainerItem: what counts is whether it is called, and
-- for which slot.
local function slurp(p) local f = assert(io.open(p, "r")); local s = f:read("*a"); f:close(); return s end
local FLAG
-- items: { { bag, slot, id, quality }, ... }; quality above 0 is marked as junk. o.skip: TOC files not read (as after
-- an update and only a /reload). o.before(M): run after the mock is made and before the addon loads.
local function boot(skin, items, o)
	o = o or {}
	package.loaded.mock = nil
	local M = require("mock")
	_G.MerchantSellAllJunkButton, _G.MerchantFrame = nil, nil
	local marks = {}
	for _, v in ipairs(items) do
		local bag, slot, id, q = v[1], v[2], v[3], v[4]
		M.put(bag, slot, { id = id, name = "Fixture " .. id, q = q, class = 15, subclass = 0, price = 12, count = 1 })
		if q > 0 then marks[id] = true end
	end
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = skin, autoSellJunk = o.auto ~= false } }, whatsNewSeen = "2.0.0" }
	_G.BagSmithCharDB = { version = 1, firstSeen = {}, junkMarks = marks }
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	if o.before then o.before(M) end
	local n
	if o.skip then
		n = {}; M.addon = n
		for line in io.lines("BagSmith/BagSmith.toc") do
			if line:match("%.lua%s*$") and not line:match("^#") then
				local p = line:gsub("\\", "/"):gsub("%s+$", "")
				if not o.skip[p] then assert(loadfile("BagSmith/" .. p))("BagSmith", n) end
			end
		end
	else
		n = M.loadAddon("BagSmith")
	end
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
local function said(M, s) for _, l in ipairs(M.log or {}) do if tostring(l):find(s, 1, true) then return true end end return false end
local function lines(M, s) local k = 0; for _, l in ipairs(M.log or {}) do if tostring(l):find(s, 1, true) then k = k + 1 end end return k end
local function shown(J) return J.btn and J.btn:IsShown() and true or false end
local function click(J) J.btn:GetScript("OnClick")(J.btn) end
local function protect(M, bag, on)
	if bag == 0 then M.backpackFlags.sellJunk = on and true or nil
	else M.bagFlags[bag] = M.bagFlags[bag] or {}; M.bagFlags[bag][FLAG] = on and true or nil end
end

------------------------------------------------------------------------
-- 1. BS23-03: the pouch's retry sells what the sale it retries was selling
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- the auditor's case: a marked item and an unmarked grey, automatic selling off, no Sell All Junk button
	local n, M, sent = boot(skin, { { 1, 1, 4131, 2 }, { 1, 2, 4132, 0 } }, { auto = false })
	local J = n.Junk
	J:UpdateSellButton()
	check(shown(J) and J:ButtonTitle() == "Sell Marked Items", skin .. ": (the pouch shows: Sell Marked Items)")
	click(J); drain(M)
	check(#sent == 1 and sent[1] == "1:1", skin .. ": (the click sent the marked item only)")
	check(J.retry == true and J.retryJunk == false and J:ButtonTitle() == "Sell Marked Items", skin .. ": it didn't sell: the retry is of marked items, and the pouch says so")
	check(said(M, "Click Sell Marked Items, the pouch on the vendor window, to try again."), skin .. ": and chat names Sell Marked Items")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 2 #15 and audit #5: the pouch by its title)
	click(J); drain(M)
	check(#sent == 2 and sent[2] == "1:1", skin .. ": the retry sends the marked item again, and not the grey (" .. table.concat(sent, " ") .. ")")
	-- the tooltip says the same
	local tip = {}
	local real = GameTooltip.AddLine
	GameTooltip.AddLine = function(_, t, ...) tip[#tip + 1] = tostring(t); if real then return real(GameTooltip, t, ...) end end
	J.btn:GetScript("OnEnter")(J.btn)
	GameTooltip.AddLine = real
	local all = table.concat(tip, "\n")
	check(all:find("1 marked item", 1, true) and not all:find("junk item", 1, true), skin .. ": its tooltip counts the marked item only (" .. all:gsub("\n", " / ") .. ")")
	-- the marked item gone from the bags (sold another way): the grey alone doesn't bring the pouch back
	M.bags[1][1] = nil; n:Scan(); drain(M)
	J:UpdateSellButton()
	check(not shown(J), skin .. ": a marked retry with no marked item left: the pouch hides (a grey alone is not its business)")
end
do   -- the auditor's control: Sell All Junk's own button there, BagSmith's click asked for, then the retry
	local n, M, sent = boot("modern", { { 1, 1, 4131, 2 }, { 1, 2, 4132, 0 } }, { auto = false })
	local J = n.Junk
	_G.MerchantSellAllJunkButton = CreateFrame("Button", "AuditNativeSellAllJunk", MerchantFrame)
	MerchantSellAllJunkButton:SetSize(32, 32); MerchantSellAllJunkButton:Show()
	J:UpdateSellButton()
	check(not shown(J), "(Sell All Junk's button there: the pouch hides)")
	local use = C_Container.UseContainerItem
	C_Container.UseContainerItem = function(b, s) use(b, s); M.fire("ADDON_ACTION_BLOCKED", "BagSmith") end
	J:SellMarked(false); drain(M)
	check(J.needsClick and shown(J) and not J.retry, "(after Sell All Junk, the game wanted a click: the pouch shows)")
	C_Container.UseContainerItem = use
	click(J); drain(M)
	check(J.retry and not J.retryJunk and J:ButtonTitle() == "Sell Marked Items", "the click didn't sell it: a marked retry")
	click(J); drain(M)
	check(#sent == 3 and sent[3] == "1:1", "the retry sends the marked item only (" .. table.concat(sent, " ") .. ")")
end
for _, skin in ipairs({ "modern", "classic" }) do
	-- an automatic sale of all junk that didn't finish: the retry is of all junk, and still sells all of it
	local n, M, sent = boot(skin, { { 1, 1, 4131, 2 }, { 1, 2, 4132, 0 } })
	local J = n.Junk
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 2, skin .. ": (the automatic sale sent both)")
	check(J.retry and J.retryJunk and J:ButtonTitle() == "Sell Junk" and shown(J), skin .. ": they didn't sell: an all-junk retry, the pouch says Sell Junk")
	check(said(M, "Click Sell Junk, the pouch on the vendor window, to try again."), skin .. ": and chat names Sell Junk")   -- (by design since 2.3.0-beta1: the plain-words pass, batch 2 #15)
	click(J); drain(M)
	check(#sent == 4 and sent[3] == "1:1" and sent[4] == "1:2", skin .. ": the all-junk retry still sends both (" .. table.concat(sent, " ") .. ")")
end
do   -- an all-junk sale where only the marked item stayed: still an all-junk retry, its words and its click agree
	local n, M, sent = boot("modern", { { 1, 1, 4131, 2 }, { 1, 2, 4132, 0 } })
	local J = n.Junk
	C_Container.UseContainerItem = function(b, s) sent[#sent + 1] = b .. ":" .. s; if s == 2 then M.bags[1][2] = nil end end
	M.fire("MERCHANT_SHOW"); drain(M)
	check(J.retry and J.retryJunk and J:ButtonTitle() == "Sell Junk", "only the marked item stayed after an all-junk sale: the pouch says Sell Junk")
	M.put(1, 3, { id = 4133, name = "Fixture 4133", q = 0, class = 15, subclass = 0, price = 12, count = 1 }); n:Scan(); drain(M)
	click(J); drain(M)
	check(sent[#sent - 1] == "1:1" and sent[#sent] == "1:3", "and its click sells all junk, as it says (" .. table.concat(sent, " ") .. ")")
end

------------------------------------------------------------------------
-- 2. BS23-02: the pouch follows a bag's Sell Junk setting, and nothing sells by itself
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, sent = boot(skin, { { 1, 1, 4131, 2 } })
	local J, BS = n.Junk, n.BagSorting
	protect(M, 1, true)
	M.fire("MERCHANT_SHOW"); drain(M)
	check(not shown(J) and #sent == 0, skin .. ": (the bag ignores Sell Junk: no pouch, nothing sold)")
	check(BS:Set(1, "sellJunk", false), skin .. ": (asked to stop ignoring it)")
	check(not shown(J), skin .. ": not answered yet: still no pouch")
	M.bagReply(); drain(M)
	check(shown(J), skin .. ": the game says it no longer ignores the bag: the pouch shows, with no other event")
	check(#sent == 0, skin .. ": and nothing sold by itself (automatic selling is on)")
	check(BS:Set(1, "sellJunk", true), skin .. ": (asked to ignore it again)")
	check(not shown(J), skin .. ": a request to ignore it: the pouch hides at once")
	M.elapse(); drain(M)
	check(not shown(J) and #sent == 0, skin .. ": the menu's two-second wait ends, no answer: still hidden, nothing sold")
	M.bagReply(function() return true end); drain(M)
	-- (by design since 2.0.0-beta25, the beta24 re-audit's BS24-01: no answer of the game's ends a hold, a refusal included; the player's
	-- own "stop ignoring" does, and BagSmith's menu shows the held bag ticked meanwhile. It said: "the game turns the
	-- request down: the pouch is back, nothing sold by itself")
	check(not shown(J) and #sent == 0 and BS:Has(1, "sellJunk"), skin .. ": the game turns the request down: still held, and the menu shows it ticked")
	BS:Set(1, "sellJunk", false); drain(M)
	check(shown(J) and #sent == 0, skin .. ": unticked: the pouch is back, nothing sold by itself")
	J:SellMarked(true); drain(M)
	check(#sent == 1 and sent[1] == "1:1", skin .. ": and clicking it sells, as the game says the bag is not ignored")
end
do   -- quick clicks in BagSmith's menu, on then off, never answered
	-- (by design since 2.0.0-beta25, the beta24 re-audit: one rule for both menus, the last choice wins. This menu held
	-- such a burst for its two-second wait and the game's own menu did not; it said "on, then off, not answered: held,
	-- the pouch hides", and the pouch came back when the wait ended)
	local n, M, sent = boot("modern", { { 1, 1, 4131, 2 } }, { auto = false })
	local J, BS = n.Junk, n.BagSorting
	J:UpdateSellButton()
	check(shown(J), "(the pouch shows)")
	BS:Set(1, "sellJunk", true); BS:Set(1, "sellJunk", false)
	check(shown(J) and J:SaleState(1) == "sell" and #sent == 0, "on, then off, not answered: the last choice (stop ignoring) and the game's reading (not ignored): the pouch stays, nothing sold by itself")
end
do   -- the game changes its reading with no event of its own: the menu's wait ending still brings the pouch up to date
	local n, M, sent = boot("modern", { { 1, 1, 4131, 2 } }, { auto = false })
	local J, BS = n.Junk, n.BagSorting
	protect(M, 1, true)
	J:UpdateSellButton()
	check(not shown(J), "(ignored: no pouch)")
	BS:Set(1, "sellJunk", false); drain(M)
	protect(M, 1, false)   -- (taken, silently)
	check(not shown(J), "(the game took it with no event: nothing has redrawn the pouch yet)")
	M.elapse(); drain(M)
	check(shown(J) and #sent == 0, "the menu's wait ends: the pouch catches up, nothing sold by itself")
end
do   -- another addon put its own function in place of the game's setter, so BagSmith no longer sees the calls: its own
	-- menu still moves the pouch (its signals), and the hold of beta23 (BS:AskedToKeep) still keeps the junk
	local n, M, sent = boot("modern", { { 1, 1, 4131, 2 } }, { auto = false })
	local J, BS = n.Junk, n.BagSorting
	C_Container.SetBagSlotFlag = function(bag, flag, on) M.bagAsks[#M.bagAsks + 1] = { bag, flag, on and true or false } end   -- (the mock's own, unwatched)
	J:UpdateSellButton()
	check(shown(J), "(the pouch shows)")
	BS:Set(1, "sellJunk", true)
	-- (by design since 2.0.0-beta25: BagSmith's menu tells the sale itself, so its request is recorded even with the
	-- setter's watch lost; it was not, and BS:AskedToKeep held the junk for two seconds)
	check(not shown(J) and J.asks[1] == true and J:SaleState(1) == "keep", "the setter's watch lost: BagSmith's menu asks to ignore bag 1: recorded all the same, the pouch hides, the junk is kept")
end
do   -- the game's own bag menu
	local n, M, sent = boot("modern", { { 1, 1, 4131, 2 } })
	local J = n.Junk
	J:UpdateSellButton()
	check(shown(J), "(a marked item in bag 1: the pouch shows)")
	C_Container.SetBagSlotFlag(1, FLAG, true)   -- what the game's own bag menu does
	check(not shown(J) and #M.bagAsks == 1, "the game's own menu asks to ignore bag 1: the pouch hides at once, and the game's call went through")
	M.bagReply(); drain(M)
	check(not shown(J) and C_Container.GetBagSlotFlag(1, FLAG), "answered: still hidden")
	C_Container.SetBagSlotFlag(1, FLAG, false); M.bagReply(); drain(M)
	check(shown(J), "and back when it is turned off again")
	check(#sent == 0, "nothing sold by itself through all of it")
end
do   -- the backpack's own setter
	local n, M, sent = boot("modern", { { 0, 1, 4130, 2 } })
	local J = n.Junk
	J:UpdateSellButton()
	check(shown(J), "(a marked item in the backpack: the pouch shows)")
	C_Container.SetBackpackSellJunkDisabled(true)
	check(not shown(J) and J:SaleState(0) == "keep", "the backpack set to ignore Sell Junk with the game's own call: the pouch hides at once")
	C_Container.SetBackpackSellJunkDisabled(false)
	check(shown(J) and #sent == 0, "and back when it is turned off again; nothing sold by itself")
end

------------------------------------------------------------------------
-- 3. BS23-01: an item held back at the last moment is said, in the one Kept line
------------------------------------------------------------------------
for _, mode in ipairs({ "keep", "unknown" }) do
	for _, skin in ipairs({ "modern", "classic" }) do
		local n, M, sent = boot(skin, { { 1, 1, 4131, 2 } })
		local J = n.Junk
		local real, reads = C_Container.GetBagSlotFlag, 0
		C_Container.GetBagSlotFlag = function(b, f)
			if b == 1 and f == FLAG then
				reads = reads + 1
				if reads == 1 then return false end
				if mode == "keep" then return true end
				error("the game errs after the list was made")
			end
			return real(b, f)
		end
		J:SellMarked(true); drain(M)
		local label = skin .. ", " .. mode
		check(#sent == 0 and reads >= 2, label .. ": (on the list, then held back at the sale)")
		local want = mode == "keep" and "Kept 1 item out of the sale: 1 item in a bag that ignores Sell Junk."
			or "Kept 1 item out of the sale: 1 item in a bag whose Sell Junk setting couldn't be read."
		check(said(M, want) and lines(M, "Kept ") == 1, label .. ": one Kept line, with its reason (" .. table.concat(M.log, " / ") .. ")")
		check(not said(M, "Didn't sell") and not said(M, "Sold ") and not J.retry, label .. ": not reported as unsold or sold, and no retry offered")
	end
end
do   -- one bag ignored from the start, another at the last moment: one line for both
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 }, { 2, 1, 4132, 0 } })
	protect(M, 1, true)
	local real = C_Container.GetBagSlotFlag
	local listed = false
	local realList = n.Junk.Sellables
	n.Junk.Sellables = function(self, kind) local a, b, c, d = realList(self, kind); listed = true; return a, b, c, d end
	C_Container.GetBagSlotFlag = function(b, f) if b == 2 and f == FLAG then return listed end; return real(b, f) end
	n.Junk:AutoSell(); drain(M)
	check(#sent == 0, "(bag 1 ignored from the start, bag 2 at the last moment: nothing sent)")
	check(said(M, "Kept 2 items out of the sale: 2 items in bags that ignore Sell Junk.") and lines(M, "Kept ") == 1, "one Kept line for both (" .. table.concat(M.log, " / ") .. ")")
end

------------------------------------------------------------------------
-- 4. Option A: automatic selling waits for the restart when an update has not been fully read
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	local n, M, sent = boot(skin, { { 1, 1, 4131, 0 }, { 1, 2, 4132, 2 } }, { skip = { ["Frames/QuickSetup.lua"] = true } })
	local J = n.Junk
	check(n.LoadCheck:Incomplete(), skin .. ": (loaded as after an update and a /reload: a file not read)")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0, skin .. ": a vendor opened, automatic selling on: nothing sold by itself")
	check(said(M, "Automatic junk selling is paused until you restart the game."), skin .. ": and chat says why")
	M.fire("MERCHANT_CLOSED"); M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0 and lines(M, "Automatic junk selling is paused") == 1, skin .. ": another vendor: still nothing, and said only once")
	J:SellMarked(true); drain(M)
	check(#sent == 1 and sent[1] == "1:2", skin .. ": what the player asks for still sells (the pouch: the marked item)")
end
do
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	check(not n.LoadCheck:Incomplete(), "(every file read)")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 1 and not said(M, "paused"), "every file read: automatic selling as before")
end
do   -- the auditor's case: all four new files not read, a protected backpack, an unreadable bag 1, a plain bag 2
	local n, M, sent = boot("modern", { { 0, 1, 4130, 2 }, { 1, 1, 4131, 0 }, { 2, 1, 4132, 0 } },
		{ skip = { ["Core/BagSorting.lua"] = true, ["Core/TabIcons.lua"] = true, ["Frames/IconPicker.lua"] = true, ["Frames/QuickSetup.lua"] = true } })
	check(n.LoadCheck:Incomplete() and #n.LoadCheck:Missing() == 4 and not n.BagSorting, "(four files not read)")
	protect(M, 0, true)
	local real = C_Container.GetBagSlotFlag
	C_Container.GetBagSlotFlag = function(b, f) if b == 1 and f == FLAG then return nil end; return real(b, f) end
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0 and said(M, "Automatic junk selling is paused"), "a vendor opened: nothing sold by itself, and said")
	n.Junk:Sell("all", "button"); drain(M)
	check(#sent == 1 and sent[1] == "2:1", "a sale asked for: only bag 2's junk (" .. table.concat(sent, " ") .. ")")
	check(said(M, "ignores Sell Junk") and said(M, "couldn't be read"), "the other two kept, each with its reason")
end

------------------------------------------------------------------------
-- 5. Options B and C: a request to ignore a bag counts from the moment it is made, from anywhere, until answered
------------------------------------------------------------------------
for _, skin in ipairs({ "modern", "classic" }) do
	-- the game's own bag menu (a call BagSmith didn't make), then a vendor before the game answers
	local n, M, sent = boot(skin, { { 1, 1, 4131, 0 } })
	local J, BS = n.Junk, n.BagSorting
	C_Container.SetBagSlotFlag(1, FLAG, true)
	check(#M.bagAsks == 1 and not C_Container.GetBagSlotFlag(1, FLAG) and not BS:AskedToKeep(1), skin .. ": (the game's own menu asked; not answered; BagSmith's menu asked nothing)")
	check(J:SaleState(1) == "keep" and BS:KeepsJunk(1), skin .. ": held at once")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0, skin .. ": a vendor opened before the game answered: nothing sold")
	check(said(M, "Kept 1 item out of the sale: 1 item in a bag still being set to ignore Sell Junk."), skin .. ": and the Kept line says why")
	M.elapse(); drain(M)
	M.fire("MERCHANT_CLOSED"); M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0 and J:SaleState(1) == "keep", skin .. ": long after (any wait over), still unanswered: still nothing sold")
	M.bagReply(); drain(M)
	check(J:SaleState(1) == "keep" and J:KeptReason(1) == "bagKeeps", skin .. ": answered yes: kept, as the game now says")
end
do   -- BagSmith's own menu, answered after its two-second wait (the auditor's late acknowledgment)
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	local J, BS = n.Junk, n.BagSorting
	check(BS:Set(1, "sellJunk", true) and #M.bagAsks == 1, "(BagSmith's menu asked to ignore bag 1)")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0, "a vendor before the answer: nothing sold")
	M.elapse(); drain(M)
	check(not BS:AskedToKeep(1) and J:SaleState(1) == "keep", "the menu's wait is over, still no answer: still held (until beta24, sold here)")
	M.fire("MERCHANT_CLOSED"); M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0, "the next vendor: nothing sold")
	M.bagReply(); drain(M)
	check(J:SaleState(1) == "keep" and C_Container.GetBagSlotFlag(1, FLAG), "the late answer comes: the game ignores the bag, kept")
end
do   -- turned down: (by design since 2.0.0-beta25, the beta24 re-audit's BS24-01: no answer of the game's frees a bag, a refusal
	-- included, since an event can't be matched to its request; the player's own "stop ignoring" does. It said "the game
	-- turns the request down: its answer ends the hold", and the junk sold)
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	local J = n.Junk
	C_Container.SetBagSlotFlag(1, FLAG, true)
	M.elapse(); M.bagReply(function() return true end); drain(M)
	check(J:SaleState(1) == "keep" and J.asks[1] == true and J:KeptReason(1) == "bagWaiting", "the game turns the request down: still held, still being set")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0, "and the junk stays")
	C_Container.SetBagSlotFlag(1, FLAG, false)
	check(J:SaleState(1) == "sell", "the player turns it off: the game's reading decides, and it sells")
	M.fire("MERCHANT_CLOSED"); M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 1, "and the junk sells")
end
do   -- answers come in order: the answer to an earlier request never passes for the answer to the last
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	local J = n.Junk
	protect(M, 1, true)
	C_Container.SetBagSlotFlag(1, FLAG, false); C_Container.SetBagSlotFlag(1, FLAG, true)
	check(J:SaleState(1) == "keep", "(ignored; asked off, then on: kept)")
	M.bagReply(nil, 1); drain(M)
	check(not C_Container.GetBagSlotFlag(1, FLAG) and J:SaleState(1) == "keep" and J:KeptReason(1) == "bagWaiting",
		"the first answer (off) comes: the game reads off, but the last request (on) is not answered: held")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 0, "and nothing sold")
	M.bagReply(); drain(M)
	check(J:SaleState(1) == "keep" and J:KeptReason(1) == "bagKeeps", "the last answer: ignored, kept")
end
do   -- two bags asked: what is done for one is not done for the other
	-- (by design since 2.0.0-beta25, the beta24 re-audit's BS24-01: a refusal frees nothing; the player's "stop ignoring" for bag 1 frees
	-- bag 1 only. It said "bag 1's request turned down and answered: bag 1 sells")
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 }, { 2, 1, 4132, 0 } })
	local J = n.Junk
	C_Container.SetBagSlotFlag(1, FLAG, true); C_Container.SetBagSlotFlag(2, FLAG, true)
	M.bagReply(function() return true end, 1); drain(M)
	check(J:SaleState(1) == "keep" and J:SaleState(2) == "keep", "bag 1's request turned down and answered: both bags still held")
	C_Container.SetBagSlotFlag(1, FLAG, false)
	check(J:SaleState(1) == "sell" and J:SaleState(2) == "keep", "bag 1 turned off by the player: bag 1 sells, bag 2 still waits and keeps its junk")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 1 and sent[1] == "1:1", "and the sale sends bag 1's junk only (" .. table.concat(sent, " ") .. ")")
end
do   -- another of the bag's choices asked just before: its answer is not taken for the Sell Junk one
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	local J = n.Junk
	C_Container.SetBagSlotFlag(1, Enum.BagSlotFlags.ClassJunk, true); C_Container.SetBagSlotFlag(1, FLAG, true)
	M.bagReply(nil, 1); drain(M)
	check(J:SaleState(1) == "keep", "the bag's Junk assignment answered first: the Sell Junk request still holds")
	M.bagReply(); drain(M)
	-- (by design since 2.0.0-beta25: the player's choice is kept for the session, so a later silent change can't free it;
	-- it was forgotten once answered, J.asks[1] == nil)
	check(J:SaleState(1) == "keep" and J.asks[1] == true and J:KeptReason(1) == "bagKeeps", "then its own answer: ignored, kept by the game's word")
end
do   -- a request for one of the bag's other choices alone holds nothing
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	C_Container.SetBagSlotFlag(1, Enum.BagSlotFlags.ClassJunk, true)
	check(n.Junk:SaleState(1) == "sell", "a Junk assignment asked: nothing held")
	M.fire("MERCHANT_SHOW"); drain(M)
	check(#sent == 1, "and the junk sells")
end
do   -- on, then off, in the game's own menu, not answered: the last request (to stop ignoring) leaves the game's word in charge
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	C_Container.SetBagSlotFlag(1, FLAG, true); C_Container.SetBagSlotFlag(1, FLAG, false)
	-- (by design since 2.0.0-beta25: no count of requests; it checked n.Junk.asks[1].n == 2)
	check(n.Junk:SaleState(1) == "sell" and n.Junk.asks[1] == nil, "on then off, both unanswered: the game says not ignored, and the last word was not to: it sells, nothing remembered")
	M.bagReply(); drain(M)
	check(n.Junk:SaleState(1) == "sell" and n.Junk.asks[1] == nil, "both answered: still nothing waits")
end
do   -- a request to stop ignoring leaves the game's word in charge (nothing to wait for to keep the junk)
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	protect(M, 1, true)
	C_Container.SetBagSlotFlag(1, FLAG, false)
	check(n.Junk:SaleState(1) == "keep" and n.Junk:KeptReason(1) == "bagKeeps", "asked to stop ignoring it, not answered: the game still says ignore, kept")
	M.bagReply(); drain(M)
	check(n.Junk:SaleState(1) == "sell", "answered: it sells")
end
do   -- a game that answers at once, with no event (the beta12 test client): nothing is left waiting
	local n, M, sent = boot("modern", { { 1, 1, 4131, 0 } })
	M.bagFlagsAtOnce = true
	C_Container.SetBagSlotFlag(1, FLAG, true)
	-- (by design since 2.0.0-beta25: the choice "ignore" is kept for the session; it checked n.Junk.asks[1] == nil)
	check(n.Junk:SaleState(1) == "keep" and n.Junk.asks[1] == true, "answered at once: kept by the game's word")
	C_Container.SetBagSlotFlag(1, FLAG, false)
	check(n.Junk:SaleState(1) == "sell" and n.Junk.asks[1] == nil, "and turned off at once: it sells")
end
do   -- the backpack's own setter, answered late; with its event, and without one
	for _, event in ipairs({ true, false }) do
		local queue = {}
		local n, M, sent = boot("modern", { { 0, 1, 4130, 0 } }, { before = function(M)
			C_Container.SetBackpackSellJunkDisabled = function(on) queue[#queue + 1] = on end
		end })
		local J = n.Junk
		C_Container.SetBackpackSellJunkDisabled(true)
		check(#queue == 1 and J:SaleState(0) == "keep", (event and "with" or "without") .. " an event: the backpack asked to ignore Sell Junk: held at once")
		M.elapse(); M.fire("MERCHANT_SHOW"); drain(M)
		check(#sent == 0, (event and "with" or "without") .. " an event: nothing sold while it waits")
		M.backpackFlags.sellJunk = true
		if event then M.fire("BAG_SLOT_FLAGS_UPDATED", 0) end
		-- (by design since 2.0.0-beta25: the choice is kept for the session; it checked J.asks[0] == nil)
		check(J:SaleState(0) == "keep" and J.asks[0] == true and J:KeptReason(0) == "bagKeeps", (event and "with" or "without") .. " an event: answered, kept by the game's word")
	end
end
do   -- the game's call is left as it was, even when BagSmith's part of it fails
	local n, M, sent = boot("modern", { { 1, 1, 4131, 2 } })
	local J = n.Junk
	check(J.hookedFlags and J.hookedPack, "(both of the game's setters are watched)")
	local real = J.UpdateSellButton
	J.UpdateSellButton = function() error("a fault in BagSmith's part") end
	local ok = pcall(C_Container.SetBagSlotFlag, 1, FLAG, true)
	J.UpdateSellButton = real
	check(ok and #M.bagAsks == 1, "BagSmith's part errs: the game's call still goes through, and no error reaches it")
	check(J:SaleState(1) == "keep", "and the request still counts")
end

------------------------------------------------------------------------
-- 6. BS20-05 residual: a pass the game stops with an error says so, and tries again when asked
------------------------------------------------------------------------
local function bootPicker()
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, whatsNewSeen = "2.0.0", profiles = { Default = { skin = "modern", sheets = { { n = "Audit Tab", f = { text = "linen" }, i = 134400 } } } } }
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithWhatsNew, _G.BagSmithLoadNotice = nil, nil
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD", true, false); M.runTimers(); M.runTimers()
	n.Window:Show(); M.runTimers()
	_G.debugprofilestop = nil
	return n, M
end
do   -- the auditor's case: the spell reader errs at 20, then mends, with a match at 21
	local n, M = bootPicker()
	local T, P = n.TabIcons, n.IconPicker
	local seen, broken = {}, true
	C_Spell = { GetSpellName = function(id)
		seen[id] = (seen[id] or 0) + 1
		if id == 20 and broken then error("the game errs here") end
		if id == 21 then return "Rare Fixture" end
	end, GetSpellTexture = function() return 134411 end }
	local list, done, at, failed = T:Search("rare fixture")
	check(failed == true and done == false and #list == 0, "the reader errs at 20: the pass stops, not whole, and says it failed")
	for _ = 1, 20 do M.runTimers() end
	check(seen[21] == nil, "it isn't tried again by itself")
	broken = false
	list, done, at, failed = T:Search("rare fixture")
	check(failed == true and seen[21] == nil, "the reader mended: a search alone still doesn't retry (only the player's asking does)")
	check(T:RetryScans() == true, "asked again: a failed pass is tried once more")
	T:Search("rare fixture"); for _ = 1, 300 do M.runTimers() end
	list, done, at, failed = T:Search("rare fixture")
	check(done and not failed and #list == 1 and list[1].icon == 134411, "it goes on from 20 and finds the match at 21")
	check(seen[19] == 1 and seen[20] == 2 and seen[21] == 1, "no number read twice but the one that erred (" .. tostring(seen[19]) .. ", " .. tostring(seen[20]) .. ", " .. tostring(seen[21]) .. ")")
	check(T:RetryScans() == false, "nothing failed: nothing to retry")
end
do   -- in the picker: Search (the match past the first frame's share, so only the end of the pass can show it)
	local n, M = bootPicker()
	local P = n.IconPicker
	local broken = true
	C_Spell = { GetSpellName = function(id)
		if id == 20 and broken then error("the game errs here") end
		if id == 9000 then return "Rare Fixture" end
	end, GetSpellTexture = function() return 134411 end }
	P:Open("Audit Tab", n.Window.main)
	P:SetMode("search"); P:Typing("rare fixture"); for _ = 1, 20 do M.runTimers() end
	check(P.frame.status:GetText() == P.SPELLS_PARTIAL and P.note == P.SPELLS_PARTIAL, "the picker says the spells weren't all read: " .. tostring(P.frame.status:GetText()))
	check(P.frame.empty:GetText() == P.SPELLS_PARTIAL, "and says it in the empty grid too")
	broken = false
	P:Typing("rare fixture"); for _ = 1, 300 do M.runTimers() end
	check(#P.list == 1 and P.list[1].icon == 134411 and P.frame.status:GetText() == "1 icon", "searching again tries once more, and finds it (" .. tostring(P.frame.status:GetText()) .. ")")
end
do   -- in the picker: By Kind
	local n, M = bootPicker()
	local P = n.IconPicker
	local broken = true
	local get = function(id)
		if id == 30 and broken then error("the game errs here") end
		if id == 9000 then return 9000, "Weapon", "Daggers", nil, 134500, 2, 15 end
	end
	C_Item.GetItemInfoInstant = get
	P:Open("Audit Tab", n.Window.main)
	P:SetMode("kind"); for _ = 1, 20 do M.runTimers() end
	check(P.frame.status:GetText() == P.ITEMS_PARTIAL, "By Kind: the items weren't all read, and it says so: " .. tostring(P.frame.status:GetText()))
	broken = false
	P:SetMode("kind"); for _ = 1, 300 do M.runTimers() end
	local kinds, done, _, failed = n.TabIcons:Kinds()
	check(done and not failed and P.kind and P.kind.label == "Weapon: Daggers", "choosing By Kind again tries once more, and reads on (" .. tostring(P.kind and P.kind.label) .. ")")
end
for _, k in ipairs({ "ITEMS_PARTIAL", "SPELLS_PARTIAL" }) do
	local src = dofile("tests/plainwords.lua")(slurp("BagSmith/Frames/IconPicker.lua"))
	local text = src:match("Picker%." .. k .. " = \"([^\"]+)\"")
	check(text and #text <= 60 and not text:find("\226\128\148") and not text:find("\226\128\147"), k .. ": one line of 60 characters at most, no dashes (" .. tostring(text and #text) .. ")")
end

------------------------------------------------------------------------
-- 7. Why: the new reason, in its place
------------------------------------------------------------------------
do
	local n = boot("modern", {})
	local W = n.Why
	check(W.LABEL.bagWaiting == "In a bag still being set to ignore Sell Junk" and W.NOUN.bagWaiting[1] == "%d item in a bag still being set to ignore Sell Junk"
		and W.NOUN.bagWaiting[2] == "%d items in bags still being set to ignore Sell Junk", "the words for a bag whose request to ignore Sell Junk isn't answered")
	local at = {}
	for i, c in ipairs(W.ORDER) do at[c] = i end
	check(at.bagKeeps and at.bagWaiting == at.bagKeeps + 1 and at.bagUnread == at.bagWaiting + 1, "between a bag that ignores Sell Junk and one that couldn't be read")
end

------------------------------------------------------------------------
-- 8. The version
------------------------------------------------------------------------
local toc = slurp("BagSmith/BagSmith.toc")
local ver = toc:match("## Version: ([^\r\n]+)")
local beta = tonumber(ver and ver:match("^2%.0%.0%-beta(%d+)$"))
-- (by design since 2.1.0-beta1: a later release, 2.1.0's betas among them, is later than any 2.0.0 build)
local final = ver and (ver:match("^2%.%d+%.%d+$") or ver:match("^[3-9]%.")) and true or false
final = final or (ver and ("\n## Version: " .. ver):find("\n## Version: 2%.0%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: 2%.[1-9]") or ("\n## Version: " .. ver):find("\n## Version: [3-9]%.")) and true or false
check((beta and beta >= 24) or final, "the TOC is at 2.0.0-beta24 or later (the exact version is pinned in tests/run.lua)")
