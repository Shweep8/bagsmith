-- ======== 2.3.0-beta1: the plain-words pass ========
-- Player-facing text reworded so it reads plainly, batch by batch (1 to 11: the Disenchant Helper, the Loot Helper and
-- chat, then Settings page by page, Quick Setup, the rules editor and the /bs commands), with the fixes of the audit
-- of those batches (1 to 26). Each changed line carries a note "(2.3.0-beta1, the plain-words pass, batch N #M)" or
-- "audit #N" in the code. One decision runs through all of it (batch 5 #8): "Tick" and "Untick" are gone, a setting
-- is turned on or off and a box in a list is checked or unchecked. A few lines needed a small code change:
--   - the Disenchant Helper's refused click: "Disenchant Helper: %s. The list has updated.", its reasons plain words;
--   - the moves to the bank, the mail and a trade (Frames/Drop.lua): every reason its own sentence, a move where
--     nothing moved said on its own, and "Moved 1 stack";
--   - the vendor-window pouch named by its title (J:ButtonTitle: "Sell Marked Items", or "Sell Junk" on a retry);
--   - Settings > Keys says what a game click on Alt does ("tries the item on"), not the game's name for it.
-- (2.8.0-beta1) Every line below is read as it was before L["..."]; the few that were built from pieces are whole
-- sentences now, one for a single thing and one for several (ns.LN), so they can be translated.
-- Left alone: /bs debug lines, the /bs diagnostic commands, his own words (batch 9 #1 and #3 among them), What's New
-- and the changelog (the release's own), and ", so nothing was destroyed." wherever it is.
-- This set pins the new words, file by file as the code has them, checks the old ones are gone, and checks what the
-- pass promises everywhere: no em or en dash and no semicolon in a new line, and no "tick" in a player-facing string.

local function slurp(p) local f = assert(io.open(p, "rb")); local s = f:read("*a"); f:close(); return s end
local cache = {}
local plain = dofile("tests/plainwords.lua")   -- (2.8.0-beta1) as they read before L["..."]
local function src(p) cache[p] = cache[p] or plain(slurp(p)); return cache[p] end
local function count(s, what) local n, i = 0, 1; while true do local a, b = s:find(what, i, true); if not a then return n end n = n + 1; i = b + 1 end end

local DE, AH, MR, JK, DR = "BagSmith/Core/Disenchant.lua", "BagSmith/Core/AH.lua", "BagSmith/Core/MakeRoom.lua", "BagSmith/Core/Junk.lua", "BagSmith/Frames/Drop.lua"
local SP, QS, RL, SE = "BagSmith/Frames/SettingsPanel.lua", "BagSmith/Frames/QuickSetup.lua", "BagSmith/Frames/RuleList.lua", "BagSmith/Frames/SectionEditor.lua"
local SU, PU = "BagSmith/Frames/SectionsUI.lua", "BagSmith/Frames/Popups.lua"

-- Every new line pinned below, as the source has it, for the checks at the end (dashes, semicolons).
local NEW = {}
-- pin(tag, file, new, old...): the new words are in the file (exactly once, unless n says otherwise), and each old
-- text is nowhere in it. The words are matched as the source spells them (\" for a quote inside a string).
local function pin(tag, file, new, olds, n)
	NEW[#NEW + 1] = new
	local got = count(src(file), new)
	check(got == (n or 1), tag .. ": the new words, " .. (n or 1) .. "x in " .. file .. " (" .. got .. "): " .. new)
	if type(olds) == "string" then olds = { olds } end
	for _, old in ipairs(olds or {}) do check(not src(file):find(old, 1, true), tag .. ": the old words are gone from " .. file .. ": " .. old) end
end

------------------------------------------------------------------------
-- Batch 1: the Disenchant Helper
------------------------------------------------------------------------
pin("B1 #1", DE, "Why each one is held back, and what it's worth at a vendor, at the auction house and as materials. Click to show or hide them.",
	"Each with why it's held back and its vendor, auction and materials values.")
pin("B1 #2, audit #25", DE, [[cant = "Waiting to hear from ItemTree. Try again in a moment." }]], "ItemTree hasn't answered about it yet.")
pin("B1 #3, audit #11", DE, "The game can't tell copies of this item apart, so Disenchant Anyway can't pick out just this one.",
	{ "can't tell one copy of an item from another", "a single piece can't be offered" })
pin("B1 #4", DE, [[\nDisenchant this one anyway? Nothing happens until you click Disenchant.]], "Nothing is disenchanted until you click Disenchant.")
pin("B1 #5, audit #26", DE, [[("After %d disenchants, the estimates come from your own results."):format(DE.CALIBRATE_AT)]], "likely results come from your own disenchants")
pin("B1 #6", DE, "Ignores why it's held back, for this piece only, until you close the helper. Then click Disenchant.", "Sets its reason aside")
pin("B1 #7", DE, [["Bring back skipped items", function() DE:ClearSkipped() end)]], "Consider skipped items again")
pin("B1 #7", DE, [[("Bring back skipped items (%d skipped this session)"):format(skippedNow)]])
pin("audit #15", DE, [[ns.TextButton(f.empty, "Bring back skipped", 160,]], "Consider skipped again")
pin("B1 #8", DE, [[f.footer:SetText("Mats are estimates and get better as you disenchant.")]], "Mats are DE estimates")
pin("B1 #9, audit #4", DE, [[DE.NO_AUCTIONATOR = "The AH column shows prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use it."]],
	"to enable this column. It shows the auction house prices they have.")
pin("B1 #9, audit #4", AH, [[AH.INSTALL_HINT = "Shows auction house prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use this column."]],
	"to enable this column. It shows the auction house prices they have.")
pin("B1 #10", DE, [["%d item needs more Enchanting skill than your %d.", "%d items need more Enchanting skill than your %d.", heldBack):format(heldBack, skill)]],
	[[more Enchanting skill than %d."]])
pin("B1 #11, audit #3", DE, [["Nothing to disenchant.", "Nothing in your bags is ready to disenchant right now."]], "worth considering right now")
pin("B1 #12", DE, [[f.sub:SetText("This character can't disenchant. Disenchanting comes with the Enchanting profession.")]],
	"This character cannot disenchant (the Disenchant ability comes with Enchanting).")
pin("audit #20, as B1 #12", DE, [["This character can't disenchant.", "Disenchanting comes with the Enchanting profession."]], [["Disenchant comes with the Enchanting profession."]])
pin("B1 #13", DE, "Without Auctionator, Blackthornes Tradeskills or TradeSkillMaster, the helper only knows vendor prices, so it won't recommend anything.",
	"makes no recommendation")
pin("B1 #14", DE, "Auto Loot is off, so take the materials from the loot window after each disenchant.", "Auto Loot is off: after each cast")
pin("B1 #15, audit #10", DE, "This character can disenchant. Want the Disenchant Helper's button on your bags? It lists gear you could disenchant, takes you through it one click at a time, and its estimates get better as you disenchant.",
	{ "Add the Disenchant Helper button to your bag window?", "learns from your results" })
check(src(DE):find("\"Leveling Enchanting: disenchanting is favored.\"", 1, true), "B1: his line, Leveling Enchanting's, is as it was")

------------------------------------------------------------------------
-- Batch 2: the Loot Helper and chat messages
------------------------------------------------------------------------
pin("B2 #1", MR, [[removeTip = "Stop protecting it, so the Loot Helper can suggest it again",]], "Stop protecting it: the Loot Helper")
pin("B2 #2, audit #22", MR, [[ask = "BagSmith is set to ask before destroying that, so nothing was destroyed. Click it again and BagSmith will ask first.",]],
	"Your settings say to ask before destroying that")
pin("B2 #3", MR, "ItemTree didn't answer about that item, so nothing was destroyed. Try again in a moment, or turn off Hold Back in the Loot Helper on ItemTree's card in Settings > Addon Sources.",
	{ "ItemTree couldn't be asked about that item just now", "untick its Hold Back" })
pin("B2 #4", MR, "so it has no price. These are just your cheapest items.", "simply your cheapest")
pin("B2 #4", MR, "has no price yet, so these are just your cheapest items.")
pin("B2 #4", MR, "There's no price to compare with, so these are just your cheapest items.")
pin("B2 #5", MR, "If the game still says your bags are full, the quest gives more than %d items, and BagSmith will tell you how many more slots to free.",
	"and this will say how many more free slots you need.")
pin("B2 #6", MR, "The game doesn't say exactly how many. Make room, then %s.", "The game doesn't say how many items.", 2)   -- (one free slot, several)
-- B2 #7, his decision: the safety line stays, word for word, on all 21 refusals that had it
-- (22 since 2.8.0-beta1: the Soul Shards' one is written for one shard and for several)
check(count(src(MR), ", so nothing was destroyed.") == 22, "B2 #7: \", so nothing was destroyed.\" is kept on all 21 refusals (" .. count(src(MR), ", so nothing was destroyed.") .. ")")
pin("B2 #8", "BagSmith/Frames/Window.lua", [[ns:Print("Type |cfffac775/bs quiet|r to stop showing this line.")]], "Say |cfffac775/bs quiet|r")
pin("B2 #9", "BagSmith/Core/Init.lua", [[LC.TEXT = "BagSmith was updated while the game was running, so part of it hasn't loaded. Exit the game fully and start it again."]],
	"has not loaded yet. Please exit")
pin("B2 #10", "BagSmith/Core/Settings.lua", [[ns:Print("Some saved settings weren't valid, so they're back to their defaults.")]], "were invalid and have been reset to defaults")
pin("B2 #11", "BagSmith/Core/Sections.lua", [[ns:Print("The section \"%s\" was only shown on the tab %s. It now shows on every tab.", c.name, name)]], "; it now shows")
pin("B2 #11, audit #23", "BagSmith/Core/Sections.lua", [[ns:Print("The tab \"%s\" was filtered by the section %s. It now shows every section.", sh.n or "?", label)]], "now shows every category.")
pin("B2 #12", AH, [[ns:Print("%s kept failing to give prices, so BagSmith won't ask it again until you reload.", d.name)]], "prices stopped answering")
pin("B2 #12", "BagSmith/Core/Pawn.lua", [[ns:Print("%s kept failing to answer about upgrades, so BagSmith won't ask it again until you reload.", d.name)]], "upgrade answers stopped working")
pin("B2 #13", "BagSmith/Frames/Bank.lua", [[ns:Print("Blizzard's bank window is open now. Buy the bank slot there.")]], "Buy the bank slot in Blizzard's bank window, shown now.")
pin("B2 #14", JK, [[ns:Print("The game only sells on a click, so use Sell All Junk.")]], "The game needs a click to sell")
pin("B2 #14, audit #5", JK, [[ns:Print("The game only sells marked items on a click, so use the %s button on the vendor window.", J:ButtonTitle())]],
	{ "The game wants a click to sell marked items", "use the Sell Marked button" })
pin("B2 #15, audit #5", JK, [[ns:Print("Didn't sell: %s. Click %s, the pouch on the vendor window, to try again.", what, J:ButtonTitle())]], "(the pouch on the vendor window)")
pin("B2 #15, audit #5", JK, [["%s, and %d more"]], [[junk and "Sell Junk" or "Sell Marked")]])
pin("B2 #16", JK, [[J.UNWATCHED = "BagSmith can't see when your bags' Sell Junk settings change, so it won't sell from those bags automatically. The pouch still sells, using the game's current settings."]],
	"can't see changes to your bags' Sell Junk settings here")
pin("B2 #17", DR, [[ns:Print("The first stack of %s didn't finish moving, so the rest stayed put.", from.name or "that item")]], "didn't settle, so the rest weren't moved")
pin("B2 #18", DR, [[ns:Print("Still moving %s. Try again in a moment.", self.active.name or "the last item")]], "Still moving %s; try again")
-- B2 #19 and audit #2: every reason a sentence of its own; "Nothing moved" on its own; "Moved 1 stack"
pin("B2 #19, audit #2", DR, [[ns:Print("Moved %d of %d stacks of %s. %s", moved, total, name, why or "The rest stayed.")]], { [["the rest stayed (]], "; %s\"" })
pin("B2 #19, audit #2", DR, [["Moved %d stack of %s. %d more wouldn't fit in %s.", "Moved %d stacks of %s. %d more wouldn't fit in %s.", moved), moved, name, left, self.WHERE_NAME[where])]], "would not fit in")
pin("B2 #19, audit #2", DR, [["The rest stayed because something went wrong. Type /bs errors to see what."]], { "see /bs errors", "while topping up the stacks" }, 2)
pin("B2 #19, audit #2", DR, [["The rest stayed because the bank closed."]])
pin("B2 #19, audit #2", DR, [[("The rest stayed because %s closed."):format(self.WHERE_NAME[where])]])
pin("B2 #19, audit #2", DR, [[("The rest stayed because %s was closed and reopened."):format(self.WHERE_NAME[where])]])
pin("B2 #19, audit #2", DR, [["The rest stayed because combat started."]])
pin("B2 #19, audit #2", DR, [["The rest stayed because something was on your cursor."]], "something is on your cursor")
pin("B2 #19, audit #2", DR, [["The rest stayed because a stack couldn't be found after its click."]], "could not be found after its click")
pin("B2 #19, audit #2", DR, [["The rest stayed because a stack stayed locked."]], nil, 2)
pin("B2 #19, audit #2", DR, [["The rest stayed. The mail may be full, or the game may want a click for each stack."]], "the game wants a click for each")
pin("B2 #19, audit #2", DR, [["The rest stayed. The trade window may be full, or the game may want a click for each stack."]])
pin("B2 #19, audit #2", DR, [["The rest stayed. Your bags may be full, or the game may want a click for each stack."]])
pin("B2 #19, audit #2", DR, [["The rest stayed. Your bank may be full, or the game may want a click for each stack."]])
pin("B2 #19, audit #2", DR, [[nothing = ("Nothing moved: BagSmith couldn't find the stack of %s you clicked."):format(name)]], { "nothing moved (", "the clicked stack could not be found" })
pin("B2 #19, audit #2", DR, [[nothing = ("Nothing moved: BagSmith couldn't confirm where the stack of %s you clicked went."):format(name)]], "placement could not be confirmed")
pin("B2 #19, audit #2", DR, [[("Nothing moved: the stack of %s stayed locked."):format(name)]])
pin("B2 #19, audit #2", DR, [[("Nothing moved: %s may be full."):format(self.WHERE_NAME[where])]])
pin("B2 #19, audit #2", DR, [["Nothing moved: your bags may be full." or "Nothing moved: your bank may be full."]])
pin("B2 #20", DR, [[ns:Print("Couldn't top up the stacks of %s, so the rest go as they are.", name or "that item")]], "; the rest go as they are")
pin("B2 #21, audit #16", DE, [[ns:Print("Disenchant Helper: %s. The list has updated.", why or "that item changed")]], "the list was refreshed")
pin("B2 #21", DE, "ItemTree didn't answer about that item. Try again in a moment, or turn off Hold Back in the Disenchant Helper on ItemTree's card in Settings > Addon Sources",
	{ "ItemTree couldn't be asked about that item just now", "untick its Hold Back" })
pin("B2 #22, audit #1", DE, [[ns:Print("Disenchant Helper: the game wouldn't let BagSmith protect the Disenchant button in combat, so the Disenchant button stays off.")]],
	"guard the Disenchant button in combat, so it stays off")
-- audit #16: the reasons inside that line, in plain words
pin("audit #16", DE, [[return false, "no item was ready to disenchant" end]], [["nothing is armed"]])
pin("audit #16", DE, [[return false, "the bag couldn't be read" end]], [[could not be read"]])
pin("audit #16", DE, [[return false, "the slot couldn't be read" end]])
pin("audit #16", DE, [[return false, "that item couldn't be identified" end]], "could not be identified", 2)
pin("audit #16", DE, [[return false, "BagSmith couldn't confirm that's the item you chose with Disenchant Anyway" end]], "the piece you offered")
pin("audit #16", DE, [[return false, "BagSmith couldn't check your gear sets" end]], "gear sets could not be checked")
pin("audit #16", DE, [[return false, "that item isn't a weapon or armor" end]], "that item is not weapon or armor")
pin("audit #16", DE, [[return false, "BagSmith couldn't check whether that item is refundable" end]], "could not be checked")
pin("audit #16", DE, [[return false, "BagSmith couldn't check whether that item is tradeable" end]])
pin("audit #16", DE, [[return false, "that item's link changed, and BagSmith couldn't confirm it's the same item"]], "couldn't be confirmed as the same piece")

------------------------------------------------------------------------
-- Batch 3: Settings > Style and Windows
------------------------------------------------------------------------
pin("B3 #1", SP, [["Accent Color", "Used for highlights, selected buttons and section titles.", { info = true })]], [["Highlights, selected buttons and section titles"]])
pin("B3 #2, audit #17", SP, [[{ more = "The button's right-click menu goes too. Each bag's own options are still on that bag's window and its By Bag heading." })]],
	"The button's right-click menu goes with it.")
pin("B3 #3, audit #6", SP, "Hides the free slot counts at the bottom right of your bags and bank, the reagent bag slot's too. Those counts also open each bag in its own window, which you can still do from the bag bar.",
	"including the reagent bag slot's.")
pin("B3 #4", SP, [["Item Text Size", 0.1, "%d%%", "The size of item names, columns and headings in your bags, bank, bag windows and both helpers.")]], "How big the item text is")
pin("B3 #5", SP, "The size of the text along the bottom of your bags and bank: your gold, pinned currencies and free slots.", "How big the text is along the bottom")
pin("B3 #6", SP, "The font for your item text and the buttons along the top of your bags. Pick BagSmith's own, the game's, or one shared by another addon.",
	"in another font: BagSmith's own")
pin("B3 #7", SP, [["Lock Windows", "Stops your bags, bank, bag windows and both helpers from being moved or resized."]], "can't be moved or resized.\"")
pin("B3 #8", SP, "Fades your items, text and buttons too. Moving and combat can only make the window less opaque than this, never more.", "never make it brighter than this")
pin("B3 #9, audit #21", SP, [["The free slot counts at the bottom right open or close each bag's own window anytime.", true)]], "The footer buttons open or close")
pin("B3 #10", SP, [["Applied on top of Scale in Style. At 100%, they match the main window."]], [["On top of Scale in Style.]])
pin("B3 #11", SP, [[help = "In combat, clicks on your windows go to the game instead, so you can't use an item by accident. Turn it off to use your bags fully in combat." },]],   -- (by design since 2.3.0-beta5, Shweep: "inform that those with it turned off have more they can do in combat now")   -- (by design since 2.4.1: it works faded or not, so not "While your windows are faded"; its row lost its greyed state, so the line ends it)   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
	"While your BagSmith windows are faded in combat (Fade in Combat, above)")
pin("B3 #12, audit #7", SP, "Exclude Special Bags counts only slots any item fits in, so not a quiver's or a herb bag's. Hover over the count to see the free space in each kind of bag either way.",
	{ "counts only slots anything fits in", "every bag's room" })

------------------------------------------------------------------------
-- Batch 4: Settings > Item Icons and Tabs
------------------------------------------------------------------------
pin("B4 #1", SP, "Puts a see-through red overlay on gear, recipes and consumables whose requirements this character doesn't meet.", "translucent red overlay")
pin("B4 #2", SP, "Cooldown numbers show on an icon only when they fit. At smaller sizes, the dark sweep still shows the cooldown. List rows work the same way.",
	"Cooldown times show on an item icon")
pin("B4 #3", SP, "Choose what shows in each corner of your item icons, plus a second choice for items the first one doesn't apply to.", "with a backup for items")
pin("B4 #4, audit #24", SP, [["Some addons draw their own marks on your icons. Those aren't in the corners above, and they can cover yours. You change them in each addon's own settings.", "heading")]],
	{ "Those aren't listed here, can cover the marks you set above", "that addon's settings" })
pin("B4 #4, audit #24", SP, [["Other addons draw their own marks instead. Those aren't in the corners above, and they can cover yours. You change them in each addon's own settings.",]])
pin("B4 #5, audit #12", SP, "Check a tab to show it in Global Inventory. All is always shown, but you can move it. Only the built-in tabs show there, since tabs you make belong to your profile. Bank shows what's in your characters' banks.",
	{ "Only these built-in tabs show there", "all your characters' banks" })
pin("B4 #6", SP, [[local GLOBAL_LINE = "These apply to Global Inventory, the globe button, on every character. They aren't part of any profile, so switching profile or character doesn't change them."]],
	"These settings live outside your profiles")
pin("B4 #7", SP, [[("The indicator's color in your %s."):format(lower)]], [[("The indicator's color in your %s"):format]])
pin("B4 #7", SP, [["Item Level Color", "The color of the item level.")]], [["The color of the item level")]])

------------------------------------------------------------------------
-- Batch 5: Settings > Sections, Dynamic Sections and Custom Sections
------------------------------------------------------------------------
-- (by design since 2.7.2-beta2, Shweep: "the info tooltip prob needs to help players understand they only get a coin in
-- compact view (icons view)", and of the words put to him "help text is good": the batch's plain words are kept, and
-- his sentence about the coin now says where the coin is, 'Compact View', and how to read it; it said "At smaller
-- widths this is displayed as a coin")
pin("B5 #1", SP, "Each section's header shows what its items are worth: V for vendor, and AH when you have a price addon like Auctionator. In 'Compact View' the header shows a coin",
	{ "AH while the AH Price column is on", "At smaller widths this is displayed as a coin |T" })
check(src(SP):find("instead: hover or click it for the values. Turn it off for cleaner headers. You can still hover a section's name to see the values.\"):format(\"|TInterface\\\\MoneyFrame\\\\UI-GoldIcon:0|t\"), { info = true })", 1, true), "B5 #1: the rest of the batch's words are as they were")
check(src(SP):find("In 'Compact View' the header shows a coin %s instead: hover or click it for the values.", 1, true), "B5 #1: the sentence about the coin, with the coin drawn in it")
pin("B5 #2", SP, [["Applies when Sections is set to Combined or By Bag. By Section always gives keys their own section."]], [["When Sections is set to Combined or By Bag.]])
pin("B5 #3", SP, "and the ones below it show below. With the other two choices, its place doesn't matter.", "The other two choices pass over it.")
pin("B5 #4", SP, "Works with Split View and Compact View, under Icons View Layout in Settings > Style.", "For Split View and Compact View, in Settings > Style.", 2)
pin("B5 #5", SP, [[off = "This version of the game doesn't have equipment sets."]])
pin("B5 #5", SP, [[self:Text("This version of the game doesn't have equipment sets.")]], "This game client doesn't have equipment sets.")
pin("B5 #5", SP, [[not have and "Not in this version of the game"]], "Not in this game client")
pin("B5 #5", "BagSmith/Core/GearSets.lua", [[return nil, "This version of the game doesn't have equipment sets." end]], "This game client")
pin("B5 #6", SP, "No gear sets yet. New Gear Set... saves what you're wearing now, except your shirt and tabard.", "(shirt and tabard left out)")
pin("B5 #7", SP, [["An item goes to the first one that fits, so it's only ever in one section."]], "so it is only ever in one section")
pin("B5 #8", SP, [[off = "Recent Items is off. Turn it on in Settings > Dynamic Sections."]], "Tick Recent Items in Settings")
pin("B5 #8", SP, [[off = "Favorites is off. Turn it on in Settings > Dynamic Sections."]], "Tick Favorites in Settings")
pin("B5 #8", SP, [[off = "Gear Sets is off. Turn on Show Gear Sets as Sections in Settings > Dynamic Sections."]], "Tick Show Gear Sets as Sections")
pin("B5 #8", SP, [[tip = "Shown at vendors. Uncheck to hide it while a vendor is open.",]], "Untick to hide it while a vendor")
pin("B5 #8", SP, [[tip = "Shown at the auction house. Uncheck to hide it while the auction house is open.",]], "Untick to hide it while the auction house")
pin("B5 #8", SP, "Uncheck Vendor or AH to hide a section while you're at a vendor or the auction house.", "Untick Vendor or AH")

------------------------------------------------------------------------
-- Batch 6: Settings > Automations, Loot Helper and Disenchant Helper
------------------------------------------------------------------------
pin("B6 #1", SP, "BagSmith can answer Yes for you on the kinds you choose. With Confirm set to Always, hold Shift to answer yourself.", "choose. Hold Shift to answer yourself.")
pin("B6 #2", SP, [["Items in your bags the Loot Helper won't suggest destroying. Unlike favorites, they're treated normally everywhere else."]],
	"without making them favorites")
pin("B6 #3", SP, [[self:Text("Lists the gear in your bags you could disenchant, with what each is worth,]], "worth disenchanting")
pin("B6 #3", QS, [[de = "The Disenchant Helper lists the gear in your bags you could disenchant and takes you through it one click at a time.",]], "worth disenchanting")

------------------------------------------------------------------------
-- Batch 7: Settings > Columns, Addon Sources and General
------------------------------------------------------------------------
pin("B7 #1, audit #21", SP, [[self:Text("Used for the AH Price column, section headers, item tooltips and both helpers.")]], "Used for the AH Price column, item tooltips and both Helpers.")
pin("B7 #2", SP, "Your items' tooltips show what one sells for at the auction house, and how old that price is. Needs Auctionator,", "their auction house price each")
pin("B7 #3", SP, "Hides the game's row of bag buttons. BagSmith's own bag bar, from the button at the bottom right of your bags, does the same job.",
	{ "BagSmith's bag strip", "the button beside your slot count" })
pin("B7 #4", SP, [["Your bags window's columns in List view. Its Bank tab uses them too.")]], "(its Bank tab uses them too)")
pin("B7 #5", SP, [[.. " " .. "Check a column to show it. Item is always shown, but you can move it.")]], "Tick a column to show it.")
pin("B7 #5", SP, "Item, Who, Where and Vendor always show, in that order. Check other columns to show them after. The arrows reorder them.",
	"Tick other columns to show them after; the arrows reorder them.")
pin("B7 #6", SP, "When the window is too narrow for every column, the checked ones are set aside first, top to bottom.", "the ticked ones are set aside first")

------------------------------------------------------------------------
-- Batch 8: Settings > Profile, Keys, Sorting, Advanced and Plugins
------------------------------------------------------------------------
pin("B8 #1", SP, "Alt+Left-click an item for BagSmith's item menu: move it to a section, favorite it, mark it as junk or track it as a currency.",
	"Alt+Left-click an item opens BagSmith's item menu (Move to Section, Favorite, Mark as Junk, Track as Currency).")
pin("B8 #2, audit #18", SP, [[self:Text(("In your game, Alt+Left-click also %s, so that click does that too."):format(m[3]))]],
	{ "modifier is also Alt, so Alt+Left-click will do that too.", "so that click does both" })
for _, what in ipairs({ "links the item in chat", "tries the item on", "splits the stack", "expands the item", "opens the item's sockets" }) do
	pin("B8 #2", SP, '"' .. what .. '" }')
end
pin("B8 #3", SP, "including columns, tabs and colors.", "including columns, tabs, and colors.")

------------------------------------------------------------------------
-- Batch 9: Quick Setup (only #2 changes; #1 and #3 are his words, audit #9)
------------------------------------------------------------------------
pin("B9 #2", QS, [[imported = "You're using your imported profile, %s.",]], "Your imported profile, %s, is in use.")
check(src(QS):find([["Your bags have been opened so you can preview your choices.",]], 1, true) and not src(QS):find("so you can see each choice as you make it", 1, true),
	"B9 #1 stays his: the Welcome page's line is as it was (audit #9)")
check(src(SP):find("A light background in your accent color behind each pinned section. Pin a section by right-clicking it and selecting Pin Section.", 1, true)
	and not src(SP):find("To pin one, right-click its title and choose Pin Section.", 1, true), "B9 #3 stays his: Highlight Pinned Sections' help is as it was (audit #9)")

------------------------------------------------------------------------
-- Batch 10: the rules editor, Filters and profile codes
------------------------------------------------------------------------
pin("B10 #1", RL, [[local PICK_ASK = { type = "Check every kind you want:", slot = "Check every slot you want:", sec = "Check every section you want:" }]], "Tick every")
pin("B10 #1, audit #13", RL, [[local PICK_NONE = { type = "Check at least one kind.", slot = "Check at least one slot.", sec = "Check at least one section." }]], "Tick at least one")
pin("B10 #1", SE, [[f.scopeSome.tip = "This section is only on the tabs you check. Everywhere else, its items stay in their default section."]], "the tabs you tick")
pin("B10 #1", SE, [[or "Check at least one, or this section shows on every tab.")]], "Tick at least one")
pin("B10 #2", PU, [[f.hint:SetText("Pick two or more on one line and any of them counts.")]], "either one counts")
pin("B10 #2", SE, [[f.hint:SetText("Pick two or more on one line and any of them counts.")]], "either one counts")
pin("B10 #3", RL, [[hint = "Better than what you're wearing, according to ItemTree." },]], "by ItemTree's reckoning")
pin("B10 #4, audit #8", RL, [[note = "Made by another addon or a newer BagSmith, and kept as it is."]], "From another addon or a newer BagSmith. It's kept as it is.")
pin("B10 #5", PU, "Copy it to keep it, or give it to someone. They can import it in Settings > Profile.", "they import it in Settings > Profile")
pin("B10 #6", PU, "Paste a BagSmith profile code. It's added as a new profile, and nothing you have now changes.", "nothing you have now is changed")

------------------------------------------------------------------------
-- Batch 11: the /bs commands
------------------------------------------------------------------------
pin("B11 #1", "BagSmith/Core/Slash.lua", [[ns:Print("This version of the game doesn't report addon CPU time, so /bs cpu can't measure it.")]], "This game client doesn't report")
pin("B11 #2", "BagSmith/Core/Slash.lua", [[ns:Print("Already measuring. The result comes in a moment.")]], "Already measuring;")
-- (by design since 2.5.0-beta1: the companion is retired, controller support is built in)
-- (by design since 2.5.0-beta28, Shweep: "change it all to Gamepad")
pin("B11 #3, audit #19", "BagSmith/Core/Slash.lua", [[ns:Print("Gamepad support is built into BagSmith now. Turn on the game's Controller UI, and your bags work with your gamepad.")]],
	{ "is not installed or not active", "isn't turned on", "companion isn't installed" })

------------------------------------------------------------------------
-- The audit's fixes outside a batch's own lines
------------------------------------------------------------------------
-- #14: tick and untick elsewhere
pin("audit #14", JK, "To sell from that bag anyway, uncheck Sell Junk under Ignore this bag in its menu.", "untick Sell Junk")
pin("audit #14", "BagSmith/Frames/Drawer.lua", "Currencies you check Show on Backpack for in the game's currency tab are pinned for you when the bags open.", "Currencies you tick")
pin("audit #14", RL, [[("%d of %d checked"):format(ticked, #g.kinds)]], [["%d of %d ticked"]])
pin("audit #14", SP, [["Check a tab to show it. All is always shown, but you can move it. Save tabs of your own from the Filter panel."]], "Tick a tab to show it.")
pin("audit #14", SU, "Check the sections that should show on this tab only. A section you leave unchecked keeps showing where it does now.", "Tick the sections")
pin("audit #14", SU, [[not ticked and "Check at least one to see what goes in."]], "Tick at least one")
pin("audit #14", "BagSmith/Core/Sections.lua", [[return nil, "Check at least one thing for the items to have in common." end]], "Tick at least one thing")
-- #20: the duplicates, as their batches
pin("audit #20, as B5 #6", SU, [["Saves what you're wearing now as a gear set, except your shirt and tabard.",]], "(shirt and tabard left out)")
pin("audit #20, as B5 #6", "BagSmith/Frames/ViewList.lua", [[note.btn.tip = "Saves what you're wearing now as a gear set, except your shirt and tabard."]], "(shirt and tabard left out)")
pin("audit #20, as B5 #5", SP, [[self:Text("This version of the game offers no addon enable controls here: use the game's AddOns screen to enable or disable plugins.]], "This client offers no addon")
pin("audit #20, as B5 #5", "BagSmith/Core/API.lua", [[s.text = "Installed, dependencies couldn't be verified in this version of the game"]], "could not be verified on this client")
pin("audit #20, as B5 #5", "BagSmith/Core/API.lua", [[s.text = ("Installed, unavailable in this version of the game (%s)"):format(]], "unavailable on this client")
pin("audit #20, as B5 #5", "BagSmith/Core/API.lua", [[INCOMPATIBLE = "it is incompatible with this version of the game" }]], "incompatible with this client")
pin("audit #20", SP, [["Hold Back in the Loot Helper", "Won't suggest an item any of your upgrade addons says is an upgrade.")]], "Won't offer")
pin("audit #20", SP, [["Hold Back in the Disenchant Helper", "Holds back gear any of your upgrade addons says is an upgrade.")]])
pin("audit #20", SP, [["Hold Back in the Loot Helper", "Won't suggest an item ItemTree says to keep, or one BagSmith hasn't heard back about yet. Your junk can still be suggested, and Clear Soul Shards doesn't ask ItemTree.")]],
	"or one it hasn't answered about yet")
pin("audit #20", SP, [["Hold Back in the Disenchant Helper", "Holds back gear ItemTree says to keep, or gear BagSmith hasn't heard back about yet. Gear it keeps for its dust can still be disenchanted.")]],
	"is still offered")
-- #21: "both helpers", lowercase everywhere
pin("audit #21", SP, [["Used for the upgrade arrow on your icons, the Upgrade column in List view and both helpers."]], "both Helpers")

------------------------------------------------------------------------
-- What the pass promises everywhere
------------------------------------------------------------------------
-- No em or en dash, and no semicolon, in any line it wrote (the strings pinned above)
do
	local dash, semi = {}, {}
	for _, s in ipairs(NEW) do
		if s:find("\226\128\148", 1, true) or s:find("\226\128\147", 1, true) then dash[#dash + 1] = s end
		-- (a semicolon between two statements of the pinned code is code, not words: look inside its quotes only)
		for q in s:gmatch('"(.-[^\\])"') do if q:find(";", 1, true) then semi[#semi + 1] = q end end
	end
	check(#NEW > 150, "(the lines pinned: " .. #NEW .. ")")
	check(#dash == 0, "no em or en dash in a new line: " .. table.concat(dash, " | "))
	check(#semi == 0, "no semicolon in a new line: " .. table.concat(semi, " | "))
end

-- Every string in the addon's code, comments left out, so the checks below read only what a player can see
local function strings(text)
	local out, i, n = {}, 1, #text
	while i <= n do
		local c = text:sub(i, i)
		if text:sub(i, i + 1) == "--" then
			local eq = text:match("^%-%-%[(=*)%[", i)
			if eq then
				local _, e = text:find("]" .. eq .. "]", i, true); i = (e or n) + 1
			else
				local e = text:find("\n", i, true); i = (e or n) + 1
			end
		elseif text:match("^%[=*%[", i) then
			local eq = text:match("^%[(=*)%[", i)
			local s = i + #eq + 2
			local a, e = text:find("]" .. eq .. "]", s, true)
			out[#out + 1] = text:sub(s, (a or n + 1) - 1); i = (e or n) + 1
		elseif c == '"' or c == "'" then
			local j, buf = i + 1, {}
			while j <= n and text:sub(j, j) ~= c do
				if text:sub(j, j) == "\\" then buf[#buf + 1] = text:sub(j, j + 1); j = j + 2 else buf[#buf + 1] = text:sub(j, j); j = j + 1 end
			end
			out[#out + 1] = table.concat(buf); i = j + 1
		else
			i = i + 1
		end
	end
	return out
end
-- The addons' Lua files, as the TOCs list them
local FILES = {}
for _, toc in ipairs({ "BagSmith/BagSmith.toc", "tests/fixtures/BagSmith_Gamepad/BagSmith_Gamepad.toc", "BagSmith_ExamplePlugin/BagSmith_ExamplePlugin.toc" }) do
	local dir = toc:match("^(.*/)")   -- (by design since the Gamepad companion moved to tests/fixtures: the whole folder path)
	for line in (slurp(toc) .. "\n"):gmatch("(.-)\r?\n") do
		local f = line:match("^%s*([^#%s][^%s]-%.lua)%s*$")
		if f and not f:find("^Libs[/\\]") then FILES[#FILES + 1] = dir .. f:gsub("\\", "/") end
	end
end
check(#FILES > 40, "(the addons' own files, from their TOCs: " .. #FILES .. ")")

-- No "tick" or "untick" in a player-facing string (batch 5 #8). What's New keeps its earlier releases' notes as they
-- shipped (the release's own, not this pass's).
do
	local found, scanned = {}, 0
	for _, f in ipairs(FILES) do
		if f ~= "BagSmith/Frames/WhatsNew.lua" then
			for _, s in ipairs(strings(slurp(f))) do
				scanned = scanned + 1
				local l = " " .. s:lower():gsub("[^%a]", " ") .. " "
				for _, w in ipairs({ "tick", "ticks", "ticked", "ticking", "untick", "unticks", "unticked", "unticking" }) do
					if l:find(" " .. w .. " ", 1, true) then found[#found + 1] = f .. ": " .. s:sub(1, 80) end
				end
			end
		end
	end
	check(scanned > 5000, "(strings read: " .. scanned .. ")")
	check(#found == 0, "no \"tick\" or \"untick\" in a player-facing string: " .. table.concat(found, " | "))
	-- and none in the READMEs that ship with the addons
	for _, f in ipairs({ "BagSmith/README.md", "tests/fixtures/BagSmith_Gamepad/README.md" }) do
		local l = " " .. slurp(f):lower():gsub("[^%a]", " ") .. " "
		check(not l:find(" tick ", 1, true) and not l:find(" untick ", 1, true), "no \"tick\" in " .. f)
	end
	check(slurp("BagSmith/README.md"):find("Currencies you check Show on Backpack for in the game are pinned for you.", 1, true), "the README: Currencies you check Show on Backpack")
	check(slurp("tests/fixtures/BagSmith_Gamepad/README.md"):find('and turn on "Controller browsing (alpha)".', 1, true), "the Gamepad README: turn on Controller browsing (a setting)")
	-- and the public docs that quote the addon's words
	check(slurp("docs/USING-PLUGINS.md"):find("| Installed, unavailable in this version of the game |", 1, true) and not slurp("docs/USING-PLUGINS.md"):find("on this client", 1, true),
		"Using Plugins quotes the Plugins page's status as it reads now (audit #20)")
	check(slurp("README.md"):find("tooltips and both helpers. No plugin needed.", 1, true) and not slurp("README.md"):find("both Helpers", 1, true), "the README: both helpers, lowercase (audit #21)")
end

-- No em or en dash in any string of a file the pass touched
do
	local found = {}
	for _, f in ipairs({ DE, AH, MR, JK, DR, SP, QS, RL, SE, SU, PU, "BagSmith/Core/Init.lua", "BagSmith/Core/Settings.lua", "BagSmith/Core/Sections.lua",
		"BagSmith/Core/Pawn.lua", "BagSmith/Core/GearSets.lua", "BagSmith/Core/Slash.lua", "BagSmith/Core/API.lua", "BagSmith/Frames/Window.lua",
		"BagSmith/Frames/Bank.lua", "BagSmith/Frames/Drawer.lua", "BagSmith/Frames/ViewList.lua" }) do
		for _, s in ipairs(strings(slurp(f))) do
			if s:find("\226\128\148", 1, true) or s:find("\226\128\147", 1, true) then found[#found + 1] = f .. ": " .. s:sub(1, 80) end
		end
	end
	check(#found == 0, "no em or en dash in any string of the files the pass touched: " .. table.concat(found, " | "))
end

------------------------------------------------------------------------
-- In the running addon: the tables hold the new words
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	M.put(0, 1, { id = 2589, name = "Linen Cloth", q = 1, count = 5, class = 7, subclass = 5, price = 13 })
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.2.1" }
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local D = n.Disenchant
	check(D.HELD_INFO.itemtreewait.cant == "Waiting to hear from ItemTree. Try again in a moment.", "B1 #2: the held-back reason ItemTree's wait gives")
	check(D.HELD_TIP_SUB == "Why each one is held back, and what it's worth at a vendor, at the auction house and as materials. Click to show or hide them.", "B1 #1: Show Held Back's tooltip")
	check(D.NO_AUCTIONATOR == "The AH column shows prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use it.", "B1 #9: a row's tooltip without a price addon")
	check(n.AH.INSTALL_HINT == "Shows auction house prices from Auctionator, Blackthornes Tradeskills or TradeSkillMaster. Install one to use this column.", "audit #4: the greyed AH Price column")
	check(n.AH:ColumnText() == n.AH.INSTALL_HINT, "audit #4: without a price addon, the AH Price column's tip is that line")
	check(n.Junk.HOLD_HINT:find("uncheck Sell Junk under Ignore this bag in its menu.", 1, true) ~= nil, "audit #14: the Junk hold hint")
	check(n.LoadCheck.TEXT == "BagSmith was updated while the game was running, so part of it hasn't loaded. Exit the game fully and start it again.", "B2 #9: the load check's line")
	check(n.QuickSetup.DONE.imported:format("Raid") == "You're using your imported profile, Raid.", "B9 #2: the Done page with an imported profile")
	check(n.SettingsPanel.ROWS.combatLock.help == "In combat, clicks on your windows go to the game instead, so you can't use an item by accident. Turn it off to use your bags fully in combat.",   -- (by design, 14 Dec: "in combat", never "in a fight", Shweep)
		"B3 #11: Prevent Accidental Clicks in Combat, in Settings and Quick Setup alike")   -- (by design since 2.4.1: it works faded or not)
	check(n.MakeRoom.LISTS.protect.removeTip == "Stop protecting it, so the Loot Helper can suggest it again", "B2 #1: the Protected list's remove button")
	-- the pouch's title, as the messages now name it (audit #5)
	n.Junk.retry, n.Junk.retryJunk = nil, nil
	check(n.Junk:ButtonTitle() == "Sell Marked Items", "audit #5: the pouch's title is Sell Marked Items")
	n.Junk.retry, n.Junk.retryJunk = true, true
	check(n.Junk:ButtonTitle() == "Sell Junk", "audit #5: and Sell Junk on a retry of all junk")
	n.Junk.retry, n.Junk.retryJunk = nil, nil
	-- the refused click: one sentence, then the frame's own (batch 2 #21, audit #16)
	local before = #M.log
	D.combatGuard = false; D.warnedGuard = nil
	D.current = nil
	local okNow, why = D:LiveCheck(nil)
	check(okNow == false and why == "no item was ready to disenchant", "audit #16: nothing armed, in plain words (" .. tostring(why) .. ")")
	check((n.errors or 0) == 0 and #M.log >= before, "no errors")
end

------------------------------------------------------------------------
-- In the running addon: Settings > Keys, with the game's clicks on Alt (batch 8 #2, audit #18)
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.2.1" }
	_G.GetModifiedClick = function() return "ALT" end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	local P = n.SettingsPanel
	P:Show(); M.runTimers()
	P:ShowPage("keys"); M.runTimers()
	local got = {}
	for _, w in ipairs(P.pools.text or {}) do if w:IsShown() then got[#got + 1] = w.text.text end end
	local all = table.concat(got, " // ")
	check(all:find("Alt+Left-click an item for BagSmith's item menu: move it to a section, favorite it, mark it as junk or track it as a currency. // "
		.. "In your game, Alt+Left-click also links the item in chat, so that click does that too. // "
		.. "In your game, Alt+Left-click also tries the item on, so that click does that too. // "
		.. "In your game, Alt+Left-click also splits the stack, so that click does that too. // "
		.. "In your game, Alt+Left-click also expands the item, so that click does that too. // "
		.. "In your game, Alt+Left-click also opens the item's sockets, so that click does that too.", 1, true) ~= nil,
		"B8 #1 and #2: the item menu's line, then one line for each game click on Alt, saying what it does: " .. all)
	check(not all:find("modifier", 1, true) and not all:find("Dress Up", 1, true), "no game names for the clicks, no \"modifier\"")
	_G.GetModifiedClick = function(a) return a == "SPLITSTACK" and "ALT" or "SHIFT" end
	P:Refresh(); M.runTimers()
	got = {}
	for _, w in ipairs(P.pools.text or {}) do if w:IsShown() then got[#got + 1] = w.text.text end end
	all = table.concat(got, " // ")
	check(all:find("In your game, Alt+Left-click also splits the stack, so that click does that too.", 1, true) and not all:find("tries the item on", 1, true),
		"only Split Stack on Alt: that one line (" .. all .. ")")
	_G.GetModifiedClick = nil
	check((n.errors or 0) == 0, "no errors")
end

------------------------------------------------------------------------
-- In the running addon: moving stacks to the mail (batch 2 #19, audit #2)
------------------------------------------------------------------------
do
	package.loaded.mock = nil
	local M = require("mock")
	local function stock() for s = 1, 4 do M.put(0, s, { id = 2589, name = "Linen Cloth", q = 1, count = s == 4 and 3 or 20, stack = 20, class = 7, subclass = 5, price = 1 }) end end
	stock()
	_G.BagSmithCharDB = { version = 1, firstSeen = {} }
	_G.BagSmithDB = { version = 2, chars = {}, cache = {}, profiles = { Default = { skin = "modern" } }, whatsNewSeen = "2.2.1" }
	_G.MailFrame = CreateFrame("Frame", "MailFrame", UIParent); _G.SendMailFrame = CreateFrame("Frame", "SendMailFrame", MailFrame); MailFrame:Hide(); SendMailFrame:Hide()
	_G.TradeFrame = CreateFrame("Frame", "TradeFrame", UIParent); TradeFrame:Hide()
	_G.ATTACHMENTS_MAX_SEND = 12; _G.MAX_TRADE_ITEMS = 7
	local mail = {}
	_G.GetSendMailItem = function(i) local a = mail[i]; if a then return a.name, a.id end end
	_G.GetSendMailItemLink = function(i) local a = mail[i]; if a and a.id then return "|Hitem:" .. a.id .. ":0|h[" .. a.name .. "]|h" end end
	_G.GetTradePlayerItemInfo = function() return nil end
	local n = M.loadAddon("BagSmith")
	M.fire("ADDON_LOADED", "BagSmith"); M.fire("PLAYER_ENTERING_WORLD"); M.runTimers(); M.runTimers()
	n:Set("mergeStacks", true); M.runTimers()
	n.Window:Show(); M.runTimers(); M.runTimers()
	local function linenButton()
		n:Scan(); M.runTimers(); n.Window.main:Refresh(true, "test"); M.runTimers()
		for _, b in ipairs(n.Buttons.all) do if b:IsShown() and b.rec and b.rec.itemID == 2589 and b.rec.merged then return b end end
	end
	local function said() return M.log[#M.log] or "" end
	local function clearLog() for i = #M.log, 1, -1 do M.log[i] = nil end end
	local function attach(bag, slot) local it = M.bags[bag][slot]; mail[#mail + 1] = { name = it.name, id = it.id }; it.locked = true end
	local used = {}
	local function rightClick(b) b.scripts.OnMouseDown(b, "RightButton"); attach(b.rec.bag, b.rec.slot); b.scripts.OnClick(b, "RightButton") end
	local function run() for _ = 1, 30 do M.runTimers() end end
	local function fresh() M.fire("MAIL_SEND_SUCCESS"); stock(); mail = {}; used = {} end
	MailFrame:Show(); SendMailFrame:Show(); M.fire("MAIL_SHOW")
	-- what didn't fit: "Moved 2 stacks of Linen Cloth. 2 more wouldn't fit in the mail."
	C_Container.UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot; attach(bag, slot) end
	fresh(); for i = 1, 10 do mail[i] = { name = "Rough Stone", id = 2835 } end
	local b = linenButton(); clearLog()
	rightClick(b); run()
	check(said():find("Moved 2 stacks of Linen Cloth. 2 more wouldn't fit in the mail.", 1, true) ~= nil, "two of four fit: a sentence for each part (" .. said() .. ")")
	-- one stack: "Moved 1 stack", not "1 stacks" (one slot left, which the clicked stack takes once the game attaches it,
	-- after the click here: the job starts, and after the top-up finds no room for the rest)
	fresh(); for i = 1, 11 do mail[i] = { name = "Rough Stone", id = 2835 } end
	b = linenButton(); clearLog()
	b.scripts.OnMouseDown(b, "RightButton"); b.scripts.OnClick(b, "RightButton"); attach(b.rec.bag, b.rec.slot)
	run()
	check(said():find("Moved 1 stack of Linen Cloth. 3 more wouldn't fit in the mail.", 1, true) ~= nil,
		"one slot: \"Moved 1 stack\", never \"1 stacks\" (" .. said() .. ")")
	check(not said():find("1 stacks", 1, true), "never \"1 stacks\"")
	-- a follower that locks but the mail didn't take: the reason its own sentence
	fresh()
	C_Container.UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot; M.bags[bag][slot].locked = true end
	b = linenButton(); clearLog()
	rightClick(b); run()
	check(said():find("Moved 1 of 4 stacks of Linen Cloth. The rest stayed because a stack stayed locked.", 1, true) ~= nil, "a stack stayed locked: said as a sentence (" .. said() .. ")")
	-- a follower the mail didn't take at all
	fresh()
	C_Container.UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot end
	b = linenButton(); clearLog()
	rightClick(b); run()
	check(said():find("Moved 1 of 4 stacks of Linen Cloth. The rest stayed. The mail may be full, or the game may want a click for each stack.", 1, true) ~= nil,
		"the mail may be full: two sentences after the count (" .. said() .. ")")
	-- the clicked stack locked but not on the mail: nothing moved, said on its own
	fresh()
	C_Container.UseContainerItem = function(bag, slot) used[#used + 1] = bag .. ":" .. slot; attach(bag, slot) end
	b = linenButton(); clearLog()
	b.scripts.OnMouseDown(b, "RightButton")
	M.bags[b.rec.bag][b.rec.slot].locked = true
	b.scripts.OnClick(b, "RightButton")
	run()
	check(said():find("Nothing moved: the stack of Linen Cloth stayed locked.", 1, true) ~= nil and not said():find("Moved 0", 1, true),
		"nothing moved: its own line, without \"Moved 0 of 4 stacks\" in front (" .. said() .. ")")
	-- no mouse-down count: nothing can be told
	fresh()
	b = linenButton(); clearLog()
	local members = {}; for _, m in ipairs(b.rec.members) do members[#members + 1] = { bag = m.bag, slot = m.slot } end
	n.Drop.tradeBaseline = nil
	attach(b.rec.bag, b.rec.slot)
	n.Drop:MoveRest({ itemID = 2589, members = members, name = "Linen Cloth", where = "mail", first = { bag = b.rec.bag, slot = b.rec.slot } })
	run()
	check(said():find("Nothing moved: BagSmith couldn't confirm where the stack of Linen Cloth you clicked went.", 1, true) ~= nil and not said():find("Moved 0", 1, true),
		"no count from the mouse-down: nothing moved, said on its own (" .. said() .. ")")
	check((n.errors or 0) == 0, "no errors")
	_G.MailFrame, _G.SendMailFrame, _G.TradeFrame = nil, nil, nil
end
