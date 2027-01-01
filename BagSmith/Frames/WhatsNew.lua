--[[
	BagSmith - Frames/WhatsNew.lua

	A small "What's New" card for notable releases. Shown once per notable
	version, the first time the bags open after updating (never at login,
	never in combat, never on a first install), beside the bags window.
	"Got It" or the close button marks it seen. Remembered per account, so
	alts don't see it again. Reopen any time from the "What's New" button at
	the bottom left of Settings, or /bs new. Bug-fix releases add no entry,
	so nothing appears for them.

	The card has a tab for each of the last five notable releases, newest
	first, opening on the newest (after an update, on that update). It's
	sized to the tallest of them, so switching tabs doesn't jump.

	Testing (hidden, not in /bs help): "/bs new reset" makes the next bag open
	behave as the first after updating; "/bs new reset skipped" goes back
	far enough that all tabbed releases count as unseen.
--]]
local ADDON, ns = ...
-- (2.8.0-beta1) The window's own words are in the language in use. The cards are in English, on purpose: they are read
-- once, and there are many of them.
local L = ns.L
local WN = {}
ns.WhatsNew = WN

-- Newest first. Only notable releases get an entry; keep a handful of short
-- bullets that say what it is and where to turn it on.
WN.ENTRIES = {
	-- (2.7.5) 2.7.5's card: the better values, the reason for a suggestion to sell, the error in dungeons. An
	-- update's card, as 2.7.4's: a button under 2.7's tab; it does not open by itself.
	{ v = "2.7.5", heading = "BagSmith 2.7.5", items = {
		"|cfffac775Better Disenchant Values:|r some of what the Disenchant Helper expected from your items was wrong, so the value it showed could be too high or too low. Every item level has been checked and corrected, so its advice may change for items you already have, most of all for green weapons. Your own results still take over after 20 disenchants in a range.",
		"|cfffac775Why It Suggests Selling:|r when disenchanting would pay more, but by less than you ask for in Settings, the Disenchant Helper now says so under its suggestion. Hover the item to see the prices behind it.",
		"|cfffac775No More Error in Dungeons:|r in dungeons, raids and PvP matches, BagSmith could show an error in chat. It was harmless, and it no longer happens.",
	} },
	-- (2.7.4-beta1) 2.7.4's card, its one fix (RULES: a release a player can notice gets an entry, patches included). An
	-- update's card, as 2.7.3's: a button under 2.7's tab; it does not open by itself.
	{ v = "2.7.4", heading = "BagSmith 2.7.4", items = {
		"|cfffac775No More Flickering Bags:|r after you opened your bags, your items could start flickering and not stop until a /reload. BagSmith no longer gets stuck like that.",
	} },
	-- (2.7.3-beta2, Shweep: "And yes a what's new for this") 2.7.3's card, everything in the patch: the 'Blizzard's Bags'
	-- button no longer leaves the game refusing items after the bank (beta1), every grey item dimmed (beta2), the
	-- helpers' lists with a gamepad (beta2). An update's card, as 2.7.2's: a button under 2.7's tab, with NEW on it and
	-- on Settings' What's New button until it is opened. It does not open by itself (no opens = true: not asked for).
	{ v = "2.7.3", heading = "BagSmith 2.7.3", items = {
		"|cfffac775Your Items After a Bank Visit:|r after using the 'Blizzard's Bags' button and then visiting the bank, the game could refuse to use some items until a /reload, like learning a recipe or putting a spike on a shield. BagSmith no longer causes this, and the button still opens Blizzard's bags in one click.",
		"|cfffac775All Your Grey Items Dimmed:|r with 'Dim Junk' on, every grey item is dimmed now, even ones a vendor won't buy. The coin still marks only what 'Sell All Junk' will sell.",
		"|cfffac775Helper Lists with a Gamepad:|r in the Loot Helper and the Disenchant Helper, Up and Down now always go through the list row by row. In the Disenchant Helper, Down from the last row goes to 'Results', and Up from there goes back to the list.",
		-- (2.7.3, the release: "everything in this patch", as 2.7.2's card had it, so the ? his last test asked for too)
		"|cfffac775A Tidier Disenchant Helper:|r a price that isn't known yet now shows as a ?, instead of words that didn't fit. Hover the item to see which price is missing and how to get it.",
	} },
	-- (2.7.2-beta3, Shweep: "let's have a card now for this in what's new w/ everything in this patch") 2.7.2's card, the
	-- patch's changes: the sections' room (beta1), the values' own line (beta2), Blizzard's bags at the bank
	-- (beta3, made true in beta4), the bag key after the Blizzard's Bags button (beta5). An update's card: a button under 2.7's tab, with NEW on it and on Settings' What's New button until it is
	-- opened. It does not open by itself (no opens = true: not asked for).
	{ v = "2.7.2", heading = "BagSmith 2.7.2", items = {
		"|cfffac775More Room for Your Items:|r sections take up less room, so more of your items fit in the same window. Section headers are shorter, and there is a little less space around each section.",
		"|cfffac775Section Values on Their Own Line:|r with 'Show Section Values' on, a section's values now get a line of their own under its name when there is no room beside it, instead of shrinking to a coin. In 'Compact View' the header still shows the coin: hover or click it for the values. Prefer the shortest headers? Turn the values off in Settings > Sections.",
		"|cfffac775Blizzard's Bags at the Bank:|r if you use Blizzard's own bags with BagSmith's bank window, they no longer open smaller while the bank is open.",
		-- (2.7.2-beta5: "everything in this patch", so the patch's last fix too)
		"|cfffac775Back to BagSmith with Your Bag Key:|r after the 'Blizzard's Bags' button, closing Blizzard's bags with your bag key now always brings BagSmith back.",
	} },
	-- (2.7.0-beta1) 2.7's card. Shweep: "let's make this 2.7 a special holiday surprise update for gamepad users" and
	-- "there will not be a 2.6.1 it will all be 2.7 now": what the three 2.6.1 betas built (the Blizzard's Bags button)
	-- ships here, with Bind to Action Bar first. The words are his, settled line by line on 15 Dec (the heading, "A
	-- Holiday Gift - One More Update"; "yes to picture"; the note's "since Blizzard was blocking us from using the Bind
	-- to Action Bar UI, we just built our own (shrug)" and its last two sentences as he typed them). The picture is the
	-- Blizzard's Bags button's own, above the bullets with where to find it, in the gold the bullets' titles wear; the
	-- note is set in italics (WN.Italic, since the 2.6.1 betas). A new minor release: it opens by itself, once.
	{ v = "2.7.0", heading = "A Holiday Gift - One More Update",
		art = { file = "Interface\\AddOns\\BagSmith\\Media\\ui-blizzard-bags-large.tga", caption = "The new 'Blizzard's Bags' button, at the top right of your bags beside 'Global Inventory'." },
		items = {
		"|cfffac775Bind to Action Bar:|r with a gamepad, press Y on something you can use and pick 'Bind to Action Bar'. Press the button you want it on, and it's there.",
		"|cfffac775See Before You Choose:|r the chooser shows your whole bar, so free buttons are easy to find. It asks before replacing anything, and X takes back the last change.",
		-- (2.7.0-beta8, Shweep, with beta7 tested well: "can we add to What's new? as part of production, show me suggested text
		-- first"; of the text, "yes can fold 4 into 3" and "keep the new ones") Hiding the button is the button's own last
		-- sentence now (it was an item of its own, "Hide It If You Like"), and three more follow, for what the betas added
		-- after the card was written: the loot window in front, the Disenchant Helper counting every disenchant, the item
		-- menu's icons. Six items.
		"|cfffac775A Button for Blizzard's Bags:|r for the few other things only Blizzard's bags can do, click the new button at the top right of your bags and Blizzard's own bags open this once. Close them and BagSmith is back, with 'Open with the Bag Keybind' left just as you set it. To hide the button, turn on 'Hide the Blizzard's Bags Button' in Settings > General.",
		"|cfffac775Your Loot in Plain View:|r the loot window now stays in front of your bags, whether it's the game's own or another addon's. If the two share a spot on your screen, your loot is never hidden.",
		"|cfffac775Every Disenchant Counts:|r the Disenchant Helper now counts items you disenchant yourself, not only the ones started with its 'Disenchant' button, and it learns from them too.",
		"|cfffac775Icons in the Item Menu:|r every entry in an item's menu has its own icon now, so each one is quicker to spot.",
	}, note = "Why a button for Blizzard's bags? Blizzard blocks addons from starting certain actions, so there are still a few things BagSmith's bags can't do for you. The button is there for those times. And since Blizzard was blocking us from using their Bind to Action Bar UI, we just shrugged and built our own. Think of this update as a holiday gift for everyone who plays with a gamepad, and the 'real' final update before the holiday break. Happy holidays!",
	-- Someone who comes straight from 2.5 or earlier lands on this card, with 2.6's own a tab away and never opened for
	-- them: one more bullet says so, for them alone (WN:Items).
	remind = { before = "2.6.0", text = "|cfffac775New to 2.6?|r Click the 2.6 tab above for everything else that's new, like seeing the bags your alts have equipped." } },
	-- (2.6.0-beta5) the 2.6 card, drafted; (2.6.0-beta6) in Shweep's words ("Feel free to slightly improve, but these are a
	-- bit closer to what I want", "don't need 6 shown to players": five, /bs perf left to the changelog), tidied only where
	-- the cards' own rules ask (a body starts lower-case, no dash between sentences). (2.6.0-beta7) The first item says it
	-- is the bags themselves, not what is in them (Shweep: "convey better we are talking aboiut the bags themself not what
	-- is in them.. basically now you can see the actual bags not just what is in them"). A new minor release: it opens
	-- by itself once for someone updating, as 2.5's did.
	{ v = "2.6.0", heading = "BagSmith 2.6", items = {
		"|cfffac775See the Bags Your Alts Have Equipped:|r you could already see what's in an alt's bags. Now you can see the bags themselves: with the bag bar open (the center button in the footer), pick an alt in the top left dropdown and each bag they have equipped shows, so you know who needs the next bag you find. Their bank bags show on the 'Bank' tab too.",
		"|cfffac775A Character Picker on Your Bank:|r the bank window has its own alt picker now. The link button beside it keeps your bank on the same alt as your bags, or unlink it so your bank can pick its own.",
		"|cfffac775Library Books in Any Language:|r the built-in 'Library Books' section now holds all currently known library books, whatever language your game is in. It falls back to tooltip data if needed.",
		"|cfffac775A Cleaner Gamepad Highlight:|r in the Modern look, the window your gamepad is on glows with a simple outline, in the color you picked in the game's gamepad settings.",
		"|cfffac775Less Redrawing:|r when a stack's count changes and nothing moves, like loot landing on a stack you already have, BagSmith updates those items in place instead of a full bag refresh.",
	} },
	-- (2.5.0-beta31, the release candidate) the 2.5 card, in the voice Shweep asked for ("following our rules for it written
	-- plainly and with normal spoken and understandable phrasing"); the sixth as he asked ("should be more about Recent
	-- section as a Tab in addiion to or instead of"). A new minor release: it opens by itself once for someone updating,
	-- as 2.4's did. (2.5.0-beta33, Shweep: "noticed there were no single quotes added in What's New", then "want to see
	-- it, can this be a quick beta?") The names a player turns on, picks or presses in single quotes, his convention of
	-- 13 Dec ("strategically use ' ' to surround words so they can be easily understood as functionals"): not the
	-- "Settings > ..." paths (linked by their capital words), the gold titles or item names.
	{ v = "2.5.0", heading = "BagSmith 2.5", items = {
		"|cfffac775Gamepad Support, Built In:|r turn on the game's 'Controller UI' and your gamepad works in your bags, your bank and every BagSmith window. Pick up, move and use items, jump between sections with the shoulder buttons, and press 'More Actions' to open an item's menu. Prompts under each window show what each button does. You don't need the separate BagSmith Gamepad add-on anymore.",
		"|cfffac775Type With Your Gamepad:|r pick a search box or a name box and an on-screen keyboard pops up. While you search, it suggests words from what's actually in your bags.",
		"|cfffac775Move and Resize With Your Gamepad:|r choose 'Move & Size' from 'More Actions' on your bags' toolbar, or in Settings > Windows, then use the D-pad to move your bags or change their size.",
		"|cfffac775Gamepad Settings:|r Settings > Windows > Gamepad shows what each button does and lets you choose what happens when you reach the edge of your bags. Quick Setup has a 'Gamepad Setup' step for it too.",
		"|cfffac775Everything in One Grid on All:|r turn on 'All Tab Shows Combined' in Settings > Sections, and your 'All' tab shows every item together while your other tabs keep their sections. Thanks, Teozard!",
		"|cfffac775Recent Items as a Tab:|r your 'Recent Items' can now have a tab of their own, right after 'All'. Turn on 'Recent Tab' in Settings > Dynamic Sections and use it alongside the 'Recent Items' section, or turn the section off and keep just the tab. Right-click the tab to clear it. Thanks, Teozard!",
		"|cfffac775Library Books Get Their Own Section:|r books like Everyday Etiquette no longer end up in with your reagents. This works when the game is in English.",
		"|cfffac775Custom Sections Can Check Tooltips:|r add a 'Tooltip' rule in Settings > Custom Sections to catch items by words in their tooltip, like \"library's collection\".",
		"|cfffac775A Shorter Item Menu:|r 'Move to Section' is now a single row, and your sections open in a list right beside the menu.",
	} },
	-- (2.4.0-beta1) the 2.4 card, drafted in the voice of 2.3's for Shweep to keep, change or strike: a small release of
	-- four players' reports. A new minor release: it opens by itself once for someone updating, as 2.3's did.
	{ v = "2.4.0", heading = "BagSmith 2.4", items = {
		"|cfffac775Free Slots by Kind of Bag:|r the bag bar now shows how many free slots your ordinary bags have, apart from a Reagent Bag, a quiver or another special bag. Each bag's picture shows its own free slots, in your bank too, and hovering the words tells you what each special bag holds.",
		"|cfffac775Keys Stay Put in Recent Items:|r keys you already have no longer turn up in Recent Items. Rather keep keys out of it entirely? Turn off Keys in Recent Items in Settings > Dynamic Sections > Recent Items Options.",
		"|cfffac775Split Stacks With Merge Stacks On:|r a stack you split off keeps its own spot until you close your bags or clean up, so you can pick it up on its own. Drop it anywhere in your bags and it goes to a free slot.",
		"|cfffac775Windows That Open From Settings:|r Sections on a Tab, Moved Items and the item lists now open in front of Settings, and never on top of each other.",
	} },
	-- (2.3.0-beta1) the 2.3 card, drafted; (2.3.0-beta2) in Shweep's words after his tweaks ("learn from my tweaks"):
	-- titles short and naming the benefit, bodies saying the action straight, nothing that was there worded as new. The
	-- first bullet, Auto Width and Auto Height (beta2), drafted in that voice for him to keep or change.
	-- (2.3.0-beta3) the first bullet from his start: "Improved Window Size Settings: The Fit to Items option now allows you
	-- to..."; the third's place is Junk & Unusable Items now (Icon Size & Dimming became two cards).
	{ v = "2.3.0", heading = "BagSmith 2.3", items = {
		-- (2.3.0-beta5) two players found the bags locked in a fight; on Forever they needn't be
		"|cfffac775More You Can Do in Combat:|r with Prevent Accidental Clicks in Combat turned off, your bags now work in combat just as they do out of it. Switch tabs, search, and use items you just looted. Find it in Settings > Windows > Opacity, Fading & Combat.",
		"|cfffac775Improved Window Size Settings:|r The Fit to Items option can now adjust your bags' size for you. Auto Height sets the height from your first tab's items, up to the top of your screen. Auto Width sets the width from your Icons Across, or your columns in List view. Find both in Settings > Windows > Width & Height, and in Quick Setup.",
		"|cfffac775Improved Section Values:|r with a price addon like Auctionator, section headers now show what your items are worth at the auction house, by default.",
		"|cfffac775More Ways to Dim Junk:|r Dim Junk now has three looks: Sepia, as before, plus new Grayscale and Black and White. Pick one in Settings > Item Icons > At a Glance.",
		"|cfffac775Clear Your Search and Filters More Easily:|r when a search or filter is hiding items, an X shows right after the search box. Click the X to clear the filter.",
		"|cfffac775Improved Section Visibility:|r hide any of your sections while it's empty, right from its editor. Pinned sections can now hide while empty too, under Settings > Sections > Pinned Sections.",
		"|cfffac775Contextual Improvements:|r settings, the helpers, chat messages and Quick Setup now read more plainly.",
	} },
	-- (2.2.0-beta1) the 2.2 card, drafted in the voice of 2.1's for Shweep to keep, change or strike. A new minor
	-- release: it opens by itself once for someone updating, as 2.1's did.
	{ v = "2.2.0", heading = "BagSmith 2.2", items = {
		"|cfffac775Upgrade Arrows From More Addons:|r besides Pawn, the upgrade arrow can now come from Sharpie's Gear Judge or Forever Leveling BiS. Pick yours in Settings > Addon Sources > Gear Upgrades.",
		"|cfffac775Search by Slot:|r type a slot like waist, head, legs or off-hand to find the gear that goes there.",
		"|cfffac775A Tidier Bottom Row:|r hide the free slot counts or the bag bar button in Settings > Style.",
		"|cfffac775Brighten on Mouseover:|r with Fade While Moving on, point at a window while you move to see it clearly again. Find it in Settings > Windows > Opacity, Fading & Combat.",
	} },
	-- (2.1.0-beta1) the 2.1 card, drafted in the voice of 2.0's; (2.1.0, at production) the first bullet's second sentence
	-- in Shweep's words, "Rather not see the headers dedicated Clean Up button? Hide it in Settings > Style.", the other two
	-- kept as drafted. A new minor release: it opens by itself once for someone updating, as 2.0's did.
	{ v = "2.1.0", heading = "BagSmith 2.1", items = {
		"|cfffac775Clean Up From the Bag Icon:|r right-click the bag icon at the top left of your bags or bank to clean up. Rather not see the header's dedicated Clean Up button? Hide it in Settings > Style.",
		"|cfffac775Quick Setup Asks About Combat:|r choose whether your windows fade in combat, and whether clicks on them go to the game.",
		"|cfffac775Your Bank Follows Quick Setup:|r the view and sections you pick in Quick Setup now set your bank too.",
	} },
	-- (2.0.0-beta11) the 2.0 card, in Shweep's own words (30 Nov: "want these more like this... also tabs inside and
	-- outside bottom is missing"; the sixth is the one he found missing, written in the same voice). Eight bullets.
	-- (2.0.0-beta12, Shweep, of the bag sorting choices: "make sure What's New is updated to include this") a ninth,
	-- drafted in the same voice for him to keep, change or strike; before the naming and the helpers' pages.
	{ v = "2.0.0", heading = "BagSmith 2.0", items = {
		"|cfffac775A New Look for Settings:|r enjoy a redesigned and improved settings experience.",
		"|cfffac775Quick Setup:|r onboarding is now here for both new and existing BagSmith users. Open it anytime from the top of Settings.",
		"|cfffac775Graphical Selections:|r choices that change how things look, like Skin and Window Size, show a small example of each option.",
		"|cfffac775Icons on Your Tabs:|r set Tab Type to Icons, or Icons and Names, in Settings > Tabs. Right-click any tab to choose its icon.",   -- (2.0.0-beta18) was Settings > Style > Tabs; (beta26) Icons and Names
		-- (2.0.0-beta32, Shweep: "can we somewhat condense the what's new verbage on tabs especially about sides and inside
		-- and outside") one bullet for where the tabs stand, for "Tabs on the Left or Right" (Tab Position moving them to
		-- either edge, with names, icons or both) and "Tabs Outside or Inside the Window" (Tab Placement, every side); and
		-- Collapsible Tabs said in fewer words (it was "with your tabs outside the window, a handle collapses them")
		"|cfffac775Tabs Where You Want Them:|r along the bottom or on either side, outside the window or inside it.",
		"|cfffac775Collapsible Tabs:|r a handle collapses tabs outside the window. Hide Tabs in Travel Mode gives your items more room while you travel.",   -- (2.0.0-beta28; beta31: "collapses", his word)
		"|cfffac775Choose What Goes in Each Bag:|r assign a bag to equipment, consumables and more, or have Cleanup and Sell Junk leave it alone, just like the game's own bags. Right-click the Clean Up button, a bag window's icon or a bag's section (Sections: By Bag) to set it.",   -- (2.0.0-beta18) the switch named
		"|cfffac775New Uniform Naming:|r sheets are now simply called tabs, borders are universally called frames, and the reagent bag is the Reagent Bag Slot.",
		"|cfffac775Loot Helper and Disenchant Helper Have Their Own Pages:|r find them under Helpers in Settings.",
		-- (2.0.0-beta31, the 2.1.0 list folded into 2.0) drafted for Shweep to keep, change or strike
		"|cfffac775TradeSkillMaster Prices:|r BagSmith can take auction prices from TradeSkillMaster too. Pick it in Settings > Addon Sources.",
	} },
	-- (1.12.1-beta1) drafted with the beta for Shweep to keep, change or strike. An update under 1.12's tab: it never
	-- opens the card by itself.
	{ v = "1.12.1", heading = "BagSmith 1.12.1", items = {
		"|cfffac775Sorting Stays Where You Chose It:|r Global Inventory no longer borrows a sort from your bags for a column it doesn't have, such as Pawn or Favorite, and your bags no longer borrow one from it. Each uses its own sort, and yours is still there when you switch back.",
		"|cfffac775Unticked Columns:|r untick a column you had sorted by and the list goes back to your usual sort. Tick it again and its sort returns.",
	} },
	-- (1.12.0-beta4) the 1.12 card, drafted with the candidate for Shweep to keep, change or strike. Four bullets, each
	-- leading with what the player gets, as 1.11's.
	{ v = "1.12.0", heading = "BagSmith 1.12", items = {
		"|cfffac775A Pawn Column:|r in List view, see how much of an upgrade Pawn says each item is, beside a green arrow, and sort by it. Tick Pawn in Settings > Bag Columns or Bank Columns.",
		"|cfffac775Swap Bags With a Right-Click:|r right-click a bag when every bag slot is full, and pick which of the bags you're wearing it should replace.",
		"|cfffac775Columns From Other Addons:|r other addons can add their own columns to List view now. Tick one in Settings > Bag Columns like any other.",
		"|cfffac775Bag Icons on By Bag Sections:|r with Sections: By Bag, each bag's section shows that bag's icon beside its name.",
	} },
	-- (1.11.0-beta4) the 1.11 card, drafted for Shweep to keep, change or strike. Seven bullets (eight since beta6), each leading with what
	-- the player gets, as 1.10's. The third is his ask ("Leave as history and make sure new one speaks to it being
	-- changed"): 1.10.1's entry below stays as it was written, and this one says where its switch went.
	{ v = "1.11.0", heading = "BagSmith 1.11", items = {
		"|cfffac775See What Your Disenchants Gave You:|r the Disenchant Helper has a new Results button. This Session and All Time show how many items you broke down, the materials you got and what they're worth at the auction house now, and whether selling the items would have paid more.",
		"|cfffac775Auto-Open Where You Want It:|r choose where your bags open by themselves (vendors, the mailbox, trades, the auction house, the bank and the guild bank) and what happens when you leave: Always Close, Close If Auto-Opened or Never Close. Find it in Settings > Automations.",
		"|cfffac775Auto-Close Bags I Opened Has Moved:|r that switch from 1.10.1 is now the When I Leave choice in Settings > Automations, and what you had carries over. Always Close now covers trades and the guild bank too.",
		"|cfffac775Gear Sets From Your Bags:|r make a new gear set anytime from the Gear Sets tab, and rename or delete one from its menu, without a trip to Settings.",
		"|cfffac775Sections on a Sheet:|r pick a tab and tick the sections of yours that should show there, several at once. It's in Settings > Custom Sections and in each section's menu.",
		"|cfffac775More Ways to Start a Section:|r New Section From This Item now offers the kind of consumable, quest items, crafting materials and whether you can use it.",
		"|cfffac775Shorter Special Bag Settings:|r Special Bag Slot Indicators in Settings > Item Icons is one short list now. Pick a kind of bag, then set it up.",
		-- (1.11.0-beta6) an eighth, for the held-back rows Shweep asked for on 26 Nov; last, so the others keep their places
		"|cfffac775See What the Disenchant Helper Holds Back:|r click the Held Back line at the end of its list to see those items, each with the reason and its vendor, auction and materials values. Disenchant Anyway puts one in the list when you'd rather decide for yourself.",
	} },
	-- (1.10.1-beta1) drafted with the beta for Shweep to keep, change or strike (the convention since 1.9.8). An
	-- update under 1.10's tab: it never opens the card by itself.
	-- (1.10.1-beta2) the fix's bullet says who had it (the game's Use Combined Bags off); a bullet for the new setting
	{ v = "1.10.1", heading = "BagSmith 1.10.1", items = {
		"|cfffac775Bags at Vendors:|r with the game's Use Combined Bags turned off, your bags could stay shut at vendors, the mailbox, trades and the auction house, though the bag key opened them fine. They open there now.",
		"|cfffac775Auto-Close Bags I Opened:|r a new switch in Settings > General. Turn it off and bags you opened yourself stay open when you leave a vendor or the mailbox.",
		"|cfffac775Your Bag Key in Settings:|r Settings > General names the key your bags are on, such as Tab, instead of always saying B.",
	} },
	-- (1.10.0-beta12) the 1.10 card, first written as nine bullets.
	-- (1.10.0-beta16, Shweep, 23 Nov: "our what's new card is not player friendly, it's more technical than sells the
	-- new features"; on the rewrite: "rest looks better tho, ty") Seven bullets, each leading with what the player
	-- gets. The ItemTree sentence keeps the two exceptions the beta12 audit asked for (F8). The Disenchant Helper and
	-- junk line left the card; it is in the changelog. The reminder below is as it was ("we lost the reminder": it
	-- stays).
	{ v = "1.10.0", heading = "BagSmith 1.10", items = {
		"|cfffac775Sections That Sort Themselves:|r done dragging every new item to the right spot? Tell a section what belongs in it, like cloth, or gear that binds when equipped, and your loot files itself from then on. Click the pencil beside a section in Settings > Custom Sections. You'll see what lands there before you save.",
		"|cfffac775Start in One Click:|r Alt+Left-click any item and pick New Section From This Item, and BagSmith sets up a section for things like it. Or pick a ready-made one in Settings > Custom Sections: Cloth, Herbs, Gear to Sell, or Food and Drink.",
		"|cfffac775Simpler Filters:|r the Filters window is rebuilt around the same rules. Narrow your bags down in a couple of clicks, and when you like what you see, Save as Section keeps it for good.",
		"|cfffac775Tabs Your Way:|r show a section on every tab or only the ones you pick, so Cloth, Leather and Herbs can break up your Trade Goods tab while All stays tidy. Your Gear, Consumables, Trade Goods, Quest and Junk tabs now show everything of their kind, too.",
		"|cfffac775All Items, Where You Want It:|r using Sections: All? Drag the All Items title to put your pinned sections and Favorites above or below it. Pin to Top is now called Pin Section.",
		"|cfffac775Friends With Your Other Addons:|r have ItemTree? Your sections can sort by what it knows, like Used by My Professions or Needed for a Quest, and the Loot Helper and Disenchant Helper won't offer what it says to keep, apart from your junk and gear it keeps for its dust. Everything BagSmith does with Auctionator, Blackthornes Tradeskills, ItemTree and Pawn now lives in Settings > Addon Sources, each with its own switch. Auction Price Source moved there too. All of it is optional.",
		"|cfffac775A Cleaner Classic Look:|r sharper item icons and borders in the Classic skin. Thanks to Jeor!",
	},
	-- (1.10.0-beta13, the beta12 audit's F6; Shweep: "yes as a reminder") Someone who comes straight from 1.9.7 or
	-- earlier never saw 1.9.8's note: this card opens instead, and closing it marks that note seen. They get it here,
	-- in his own words, as one more bullet. Nobody else does (WN:Items).
	remind = { before = "1.9.8", text = "|cfff09595Reminder:|r if two of your characters share a first name, Global Inventory and tooltips won't be 100% accurate until you've logged in to each of them and visited the bank on each. Apologies, I wish this had been caught sooner." } },
	-- (1.9.2-beta1, Shweep) a release's updates have entries of their own, shown under its tab: 1.9.2 (Jeor's red tint)
	-- and 1.9.1 (which had no card), as Shweep approved them
	-- (1.9.8-beta1, after Shweep's "this should have had a card in what's new" on 1.9.7: an entry is drafted for every
	-- release a player can notice) two characters sharing a first name shared one saved record
	-- (1.9.8-beta2, Shweep: "One Thing to Do" becomes "Important", in the soft red 1.8's entry uses; "let's show this on
	-- next load, while we normally don't in this case we should" (opens = true: the one update that opens the card by
	-- itself); "a small notes below the bullets few lines down" in his own voice (note); and the reminder, with his
	-- apology, that Global Inventory isn't fully accurate until each such character has logged in and visited the bank)
	{ v = "1.9.8", heading = "BagSmith 1.9.8", opens = true, items = {
		"|cfffac775Shared First Names:|r two characters with the same first name, like Mara Swift and Mara Stone, no longer write over each other's saved bags, bank and gold. Each shows on its own in Global Inventory and tooltips.",
		"|cfff09595Important:|r if two of your characters share a first name, Global Inventory and tooltips won't be 100% accurate until you've logged in to each of them and visited the bank on each. Apologies, I wish this had been caught sooner.",
	}, note = "I don't usually open What's New by itself for a patch, since patches are mostly bug fixes that change little. This time I wanted you to know sooner rather than later." },
	-- (1.9.8-beta1) 1.9.7's entry, added afterwards as Shweep asked (1.9.7 was already published without one)
	{ v = "1.9.7", heading = "BagSmith 1.9.7", items = {
		"|cfffac775No Clean Up at Vendors:|r Clean Up Bags When Opened no longer runs when your bags open at a vendor, so your items stay put while you sell. The Clean Up button still works there.",
		"|cfffac775Junk Stays Dimmed:|r with Dim Junk on, junk keeps its greyed look while your bags are being cleaned up.",
	} },
	-- (1.9.6-beta1; Shweep asked whether What's New should warn players to log into every alt) no warning needed, a
	-- reassurance: client build 71037 stopped giving the realm, which hid every alt (Core/Init.lua)
	{ v = "1.9.6", heading = "BagSmith 1.9.6", items = {
		"|cfffac775Your Characters Are Back:|r a recent game update hid your other characters from tooltips, Global Inventory and your gold totals. That's fixed, and nothing was lost.",
		"|cfffac775Catching Up:|r each character shows what it had the last time you played it before the update. Log in to it once and it's up to date again.",
	} },
	-- (1.9.5, Shweep: "I do think a What's New would be nice, it's technically relevant")
	{ v = "1.9.5", heading = "BagSmith 1.9.5", items = {
		"|cfffac775Faster and Lighter:|r Global Inventory searches and redraws faster, and BagSmith takes up about a third less space.",
	} },
	-- (1.9.4-beta2, Shweep: "let's also add a what's new entry"; wording as he chose it)
	{ v = "1.9.4", heading = "BagSmith 1.9.4", items = {
		"|cfffac775Section Values in Compact View:|r Compact View now shows what each section is worth, too. Just hover over or click the little coin on a section's header.",
		"|cfffac775Show Section Values:|r prefer clean headers? Turn the values off in Settings > Sections. You can still hover a section's name to see them.",
	} },
	-- (1.9.5, Shweep: "should we just also back add 1.9.3?", "go") 1.9.3's fix, added afterwards
	{ v = "1.9.3", heading = "BagSmith 1.9.3", items = {
		"|cfffac775Unusable Weapons Too:|r the red tint now also marks weapons, shields and librams, idols or totems your class can't use, like guns and swords on a priest.",
	} },
	{ v = "1.9.2", heading = "BagSmith 1.9.2", items = {
		"|cfffac775Unusable Items in Red:|r gear, recipes and consumables your character can't use yet get a soft red tint, like armor above your level or a recipe you don't have the skill for. Turn it off in Settings > Item Icons > Appearance if you'd rather not see it. Thanks to Jeor!",
	} },
	{ v = "1.9.1", heading = "BagSmith 1.9.1", items = {
		"|cfffac775Gold at the Bank:|r hover your gold in the bank window to see every character's gold on this ruleset, just like in your bags. Hold Shift for your whole account.",
		"|cfffac775Who Has Which Currency:|r hover a pinned currency, or a row in the currency drawer, to see how many each of your characters has.",
		"|cfffac775Full-Width Pinned:|r give each pinned section a full-width row of its own in Split View and Compact View, in Settings > Style > Layout.",
	} },
	-- (1.9.0-beta9) the 1.9 card: Shweep approved the draft (16 Nov: "make sure the wording of it is easy to understand
	-- and does not sound like AI")
	{ v = "1.9.0", heading = "BagSmith 1.9", items = {
		-- (beta10, Shweep: "realm" to "ruleset", a more human last sentence; the second bullet about tooltips and alts;
		-- beta20, Shweep approved: currencies in the drawer, the same as items)
		"|cfffac775Global Inventory:|r click the globe at the top of your bags to see everything your characters on this ruleset are carrying, in one list. It shows who has each item and where it is: bags, bank or worn. Click an item more than one character has to see how many each of them has, and the same goes for currencies in the currency drawer. Down at the bottom, the Total tells you what it's all worth.",
		"|cfffac775Alts in Your Tooltips:|r item tooltips now show how many you and your alts have, and where: bags, bank or worn. That's any item tooltip, whether the item is in your bags, at the auction house, at a vendor or in a chat link. Hover your gold to see each alt's gold too. Don't want the counts? Turn them off in Settings > General > Tooltips.",
		"|cfffac775Compact View:|r in Icons view, sections can now share rows, each only as wide as it needs, so more fits on screen. Pick Full Width, Split View or Compact View in Settings > Style > Layout. Thanks to Jeor!",
		"|cfffac775Shared Disenchanting:|r what one of your characters learns from disenchanting now helps all of them.",
		-- (beta20, Shweep approved: "yeah these are good") the fonts with it: the header's buttons, and every font listed
		"|cfffac775Text and Fonts:|r make your gold, pinned currencies and free slots bigger or smaller on their own, in Settings > Style > Size. The font you pick there now shows on the buttons along the top of your bags too, and every font you have now shows up in the list.",
		"|cfffac775Bolder Borders:|r give your item icons thicker borders in Settings > Item Icons > Appearance. Thanks to Jeor!",
		"|cfffac775Count Every Free Slot:|r your free-slot count leaves out quivers, herb bags and other special bags. Prefer the full count? Change Bag Slot Count in Settings > Windows > Main Window.",
	} },
	-- (1.8.0-beta2) the 1.8 card: Shweep approved the draft (15 Nov) with BagSmith's own fonts added
	{ v = "1.8.0", heading = "BagSmith 1.8", items = {
		-- (1.8.0-beta8, Shweep: friendlier wording for all four; beta18: titles renamed, Quick Tip removed, and each
		-- "Settings > ..." names the heading it opens to)
		"|cfffac775Fonts:|r make the text in your bags, bank and helpers bigger or smaller, and pick a font you like. BagSmith now comes with nine fonts of its own, like Inter, Fira Condensed and Marcellus, and you'll find them in your other addons too. Try it in Settings > Style > Size.",
		"|cfffac775A Disenchant Helper That Learns:|r the first time a disenchant gives you something it hasn't seen, it remembers it. For higher-level gear, it learns from your own results as you go.",
		"|cfffac775Special Bag Indicators:|r your free-slot count now shows the space anything can go in. Hover it to see what's left in your quiver, herb bag, soul bag and more. Want them to stand out? Give each kind of bag its own color, as a soft glow or a colored frame, in Settings > Item Icons > Special Bag Slot Indicators.",
		-- (1.8.0-beta16, Shweep) the icon work (Jeor's PR #9), the gold quest frames
		"|cfffac775Crisper Icons:|r icons and their borders line up cleanly at any scale, and quest items now wear a gold frame (you can turn it off in Settings > Item Icons). In Classic, icons fill their slots just like the game's own bags. Thanks to Jeor!",
		"|cfffac775Profile Sharing Improved:|r like one profile on all your characters, but want each to keep its own favorites, currencies or sheets? Just uncheck them in Settings > Profile > Shared Between Characters.",
		-- (1.8.0-beta8, Shweep) in soft red, so nobody misses it
		"|cfff09595Important:|r each character now keeps its own favorites, pinned sections, custom currencies and pinned currencies. Yours carried over, so nothing is lost, but changes you make now stay with that character. Want them shared again? Check them in Settings > Profile > Shared Between Characters.",
	} },
	-- (1.7.0-beta6) the 1.7 card; (1.7.0-beta12) its text approved by Shweep (12 Nov)
	-- (1.7.0-beta8, the beta7 audit's F2; Shweep's choice) the quest promise says what it can't see, as the (i) does
	{ v = "1.7.0", heading = "BagSmith 1.7", items = {
		-- (1.7.0-beta12, Shweep's review) nine bullets: the switch and "the list's heading" in the first, Mail and Trade,
		-- Gear: Other and Consumables: Other, the header coin and Clean Up; the body scrolls when it's taller than the card
		"|cfffac775A Smarter Loot Helper:|r when your bags are full, the Loot Helper shows what it's making room for and every way to do it: free ways first, then what you'd miss least. Click another waiting item to make room for it instead. It keeps things you craft with a little longer and never offers what you still need for a quest, unless its heading is collapsed in your quest log. Hover the (i) beside the list's heading to see how it decides.",
		"|cfffac775Protect:|r the Loot Helper keeps suggesting something you'd rather keep? Choose it and click Protect, beside Destroy, and it won't suggest it again. Settings > Loot Helper lists what you've protected.",
		"|cfffac775Mail and Trade:|r right-click a merged stack at the mailbox and all of its stacks now attach, not just the one you clicked. BagSmith also tops up partial stacks as it goes, so the mail or trade window gets full stacks and uses fewer slots.",
		"|cfffac775Split Gear by Binding:|r keep the gear you can still trade apart from what's bound to you. Turn on Split Gear by Binding in Settings > Sections and Gear becomes Gear: Soulbound and Gear: BoE, with the rest in Gear: Other. Split Consumables' leftover section is now Consumables: Other to match.",
		"|cfffac775Lock Windows:|r stop your bags, bank and helpers from being moved or resized by accident. Turn it on in Settings > Windows.",
		"|cfffac775Pinned Sections Stand Out:|r Highlight Pinned Sections puts a light background in your accent color behind them (Settings > Sections). In Split View, Recent can span the whole window too: Full-Width Recent, in Settings > Style.",
		"|cfffac775Simpler Section Settings:|r Settings > Sections has one table now, where you move, pin and hide each section, instead of three long lists.",
		"|cfffac775Section Values at Any Width:|r when a section header is too narrow for its values (V and AH), as in Split View, it shows a small coin instead. Hover or click it to see them.",
		"|cfffac775Smoother Clean Up:|r Clean Up Bags no longer makes your game stutter while it sorts, even with Clean Up Bags When Opened on.",
	} },
	{ v = "1.6.0", heading = "BagSmith 1.6", items = {
		"|cfffac775Blackthornes Tradeskills Prices:|r BagSmith can now take auction prices from Blackthornes Tradeskills as well as Auctionator. It uses whichever you have; with both, pick one in Settings > Addon Sources > Auction Prices.",
		"|cfffac775Quest Starters:|r an item that begins a quest now wears a yellow \"!\" in the top left of its icon until you accept the quest. You can move it to another corner in Settings > Item Icons.",
		"|cfffac775See-Through Windows:|r turn down Background Opacity to let the world show through your bags' frame (or the whole window), and turn on Fade While Moving to dim your bags while you run. Both are in Settings > Windows > Opacity.",
		"|cfffac775Fewer Tips:|r know your way around? Turn off Show Help Tooltips in Settings > General to stop the tooltips on BagSmith's buttons and columns. Item tooltips stay.",
		"|cfffac775Narrower Windows:|r your bags can now be as narrow as 440 pixels. Drag the corner in: the toolbar folds into a few small buttons, and List view sets a few columns aside until there's room for them again (you choose which in Settings > Bag Columns).",
		"|cfffac775Smarter Disenchant Advice:|r the Disenchant Helper counts the AH's cut and leans toward disenchanting while you level Enchanting (Settings > Disenchant Helper).",
	} },
	{ v = "1.5.1", heading = "BagSmith 1.5.1", items = {
		"|cfffac775Faster Destroying:|r when the Loot Helper helps you make room, choosing an item and pressing Destroy now removes it right away. Blue and epic items, and anything whose rarity the game hasn't shown yet, still ask first, just like the game does. Junk is still one click.",
		"|cfffac775Your Choice:|r prefer to be asked every time? Turn on Ask Before Destroying in Settings > Automations > Loot Helper. Want blue and epic items gone at once too? Untick Always Ask for Rare or Better.",
		"|cfffac775Smoother Looting:|r after you make room, the Loot Helper takes one item at a time and waits for each to land in your bags, so it no longer runs into \"your bags are full\". Loot with no price gets suggestions too.",
	} },
	{ v = "1.5.0", heading = "BagSmith 1.5", items = {
		"|cfffac775Icon Corners:|r you choose what shows in each corner of your item icons. Pick a mark for each corner, and add a backup for items the first one doesn't apply to, so marks never pile on top of each other. It's all in Settings > Item Icons, a new page with everything about item icons.",
		"|cfffac775Marks from Other Addons:|r addons can now add their own marks to BagSmith's icons, the same way many already do for other bag addons. When one does, its mark shows up in a corner on its own, and you can move it like the rest.",
		"|cfffac775Split Consumables:|r want your drinks apart from your food, or potions in their own section? Turn on Split Consumables by Type (Settings > Sections) and Consumables becomes Food, Drink, Potions and more. Untick any you'd rather keep together. Searching “drink” or “potion” finds just those, too.",
	} },
	{ v = "1.4.0", heading = "BagSmith 1.4", items = {
		"|cfffac775Sort: Off:|r want your items exactly where you put them? Set Sort to Off and the window shows them in bag order, slot by slot, with the empty slots right where they are. It's on the Sort button and under Sorting & Filters.",
		"|cfffac775Pinned Sections:|r right-click a section's title and choose Pin to Top. It stays at the top, just under Recent, and in All view its items get their own section there. Drop an item on All Items to take it back out. You can also pin from Settings > Sections.",
		"|cfffac775Drop into a Free Slot:|r split a stack while you're in By Section or List view and drop it on the list: it goes to a free slot instead of back onto its stack.",
		"|cfffac775By Section:|r the By Type grouping has a clearer name, since it groups by all your sections, custom ones included.",
	} },
	{ v = "1.3.0", heading = "BagSmith 1.3", items = {
		"|cfffac775Loot Helper:|r a cleaner, calmer Loot Helper. What's waiting to loot comes first, with what it's worth and its own Skip and Exclude. Ways to free a slot without losing anything are listed before anything you'd let go; pick a row and one button does it. It even tells you when something you're picking up is worth less than what you'd give up for it.",
		"|cfffac775Why Things Are Left Out:|r when BagSmith keeps items out of a helper (favorites, gear sets, quest items, Pawn upgrades), it now says how many and why. Hover the small info icon for the list.",
		"|cfffac775Exclusion Lists:|r Never is now Exclude, and the lists are your DE Exclusion List and Loot Exclusion List, each under its helper's settings.",
		"|cfffac775Classic Style:|r the search bar and everything below it now start under the portrait, so the list gets more room.",
	} },
	{ v = "1.2.0", heading = "BagSmith 1.2", items = {
		"|cfffac775Disenchant Helper:|r enchanters, this one's for you. A new window lists the gear in your bags worth disenchanting, shows what it sells for, what it's worth on the AH, and what its materials should bring, and tells you which is the better call. Then it walks you through the pile one click at a time (or one press of a keybinding). Skip what you want to keep, Exclude for things it should stop asking about, and it learns from your own results as you go. Find it beside the Gear Sets shield once it's on, or say yes when BagSmith offers it to a character with Enchanting.",
		"|cfffac775Fewer Yes/No Boxes:|r tired of confirming every bind-on-equip piece you put on? BagSmith can click Yes for you on the kinds of box you choose, only after your own BagSmith actions unless you widen it, with a key to hold if you'd rather be asked. Off by default, under Automations.",
		"|cfffac775Mail and Trade:|r right-click a merged stack at the mailbox or in a trade window and the rest of its stacks follow, the way they already did at the bank.",
		"|cfffac775Settings:|r the Loot Helper and the Disenchant Helper have their own pages under Automations.",
	} },
	{ v = "1.1.0", heading = "BagSmith 1.1", items = {
		"|cfffac775Item Level on Icons:|r want to see gear levels at a glance? Turn on Show Item Level (ilvl) on Icons in Settings > Style > Items. Weapons and armor will show their item level in the corner of their icon, in a color you choose, so it's easy to tell apart from a stack count.",
		"|cfffac775List View:|r the iLvl column only shows a number for weapons and armor now. Everything else gets a dash. The Req column is now called Req lvl.",
		"|cfffac775Classic Style:|r all the windows and pop-ups use the same frame and background now, so everything matches. Pop-ups can be dragged by their title bar, scrollbars have their up and down arrows back, and a few small things line up better.",
		"|cfffac775Smoother Scrolling:|r the mouse wheel and the scrollbar arrows now scroll the bag window the right amount, every time.",
		"|cfffac775Pawn Arrow:|r the Pawn upgrade arrow has its own corner of the icon now, so it won't cover an item level or a gear set badge.",
	} },
	{ v = "1.0.0", heading = "BagSmith 1.0", items = {
		"|cfffac775Thank you:|r to everyone who has been using and loving BagSmith through every beta, this one's for you. BagSmith 1.0 is the first full release. Come say hello on our new Discord: the link is in Settings > About & Support.",
		"|cfffac775Plugins:|r BagSmith can now grow with optional plugins, separate add-ons that build on it without changing your everyday bags. Settings > Plugins shows what you have and lets you switch plugins on or off. Use none, and nothing changes.",
		"|cfffac775Coming soon, BagSmith Gamepad Plugin:|r browse your bags from a gamepad or controller, friendly and easy to use, just like with a keyboard and mouse. It's in alpha testing right now; when it reaches beta we'll be looking for testers, so if that's you, join the Discord.",
	} },
	{ v = "0.15.0", heading = "BagSmith 0.15", items = {
		"|cfffac775Gear Sets:|r each of your equipment sets (from the game's Equipment Manager) gets its own section, with an Equip button on its title. Settings > Dynamic Sections.",
		"|cfffac775Gear Sets Tab:|r every set slot by slot, including pieces you're wearing or keeping in the bank. Open it from the tabs, or the shield at the top right.",
		"|cfffac775Shared Pieces:|r an item in more than one set shows in each, with a small shield and the number of sets.",
		"|cfffac775Set Items Are Safe:|r they can't be marked as junk, and BagSmith never sells them or offers them in the Loot Helper.",
		"|cfffac775Recent Items:|r now only what you actually got: loot, vendors, mail, trades, quest rewards and crafting. Gear you take off and items from the bank no longer count.",
		"|cfffac775Settings Search:|r type in the box at the top of Settings to find any setting.",
		"|cfffac775Tidier Settings:|r Sections, Columns and Sheets each open into their own pages, with separate pages for your bags and your bank.",
	} },
	{ v = "0.14.0", heading = "BagSmith 0.14", items = {
		"|cfffac775Custom Sections:|r make your own sections, like Professions or Raid Night, and put any item where you want it. Drag an item onto a section title, or use the item menu. Settings > Custom Sections.",
		"|cfffac775Item Menu:|r Alt+Left-click any item, or click the three dots at the left of a row, for Move to Section, Favorite, Mark as Junk and Track as Currency in one place.",
		"|cfffac775Hide Sections at Vendors and the AH:|r keep Favorites or any section out of sight while you sell. Right-click a section title, or Settings > Sections.",
		"|cfffac775Move Every Stack at Once:|r with Merge Stacks on, right-click a merged row at the bank and all of its stacks move together.",
		"|cfffac775Search Finds Sections Too:|r type a section's name to see everything in it.",
		"|cfffac775Classic Skin Polish:|r solid, Blizzard-style dialog windows and menus.",
		"|cfffac775A Tidier Settings:|r every page is organized into cards, with a light line between settings, so it's easier to skim.",
		"|cfffac775Join the Discord:|r BagSmith has a Discord now. Come say hello, share ideas or report a bug. Links are in Settings > About & Support.",
	} },
	{ v = "0.13.0", heading = "BagSmith 0.13", items = {
		"|cfffac775Bag Bar:|r gain access to your Bag Bar from within BagSmith. A new button beside the bag counts in the bottom right brings it up. You can also hide Blizzard's Bag Bar in Settings > General.",
		"|cfffac775Sell Junk + Mark as Junk:|r mark any item as junk in the new Junk column (or with a keybinding) and it sells along with your greys. You can also sell junk automatically at vendors: Settings > Automations.",
		"|cfffac775Loot Helper:|r when your bags are too full for loot or a quest reward, it suggests what to combine, clean up or destroy, then finishes the looting for you. Settings > Automations.",
		"|cfffac775Favorites and Track as Currency:|r star items to pin them in a Favorites section at the top, and use the wallet column (or Add Item in the currency drawer) to track any item as a currency.",
		"|cfffac775Profile Sharing:|r copy your profile as a code to keep or share, or import someone else's. Settings > Profile.",
		"|cfffac775Keybindings:|r BagSmith has its own section in the game's Keybindings, plus Settings > Keybindings for Mark as Junk, Favorite Item and the rest.",
		"|cfffac775Pawn Support:|r with Pawn installed and its bag upgrade advisor on, Pawn's green upgrade arrows show on your items in BagSmith.",
	} },
	{ v = "0.12.0", heading = "BagSmith 0.12", items = {
		"|cfffac775Travel Mode:|r a compact, on-the-go view for when you're out adventuring. Click the signpost next to the close button and the toolbar and filters tuck away, leaving your items and search. Click it again anytime to get your full inventory tools back.",
		"|cfffac775Auto Travel Mode:|r if you want, Travel Mode can switch off on its own when it's time to manage your bags (at the bank, the auction house or a vendor, or while you're on a flight path) and back on when you're done. Choose which in Settings > Automations.",
	} },
	{ v = "0.11.0", heading = "BagSmith 0.11", items = {
		"|cfffac775Recent Items:|r what you picked up since logging in, at the top of your bags (also kept in their usual sections). On by default; Settings > Dynamic Sections.",
		"|cfffac775Icon Split View:|r in icon view, sections can sit side by side. Settings > Style.",
		"|cfffac775AH Prices:|r with Auctionator installed, add an AH Price column in Settings > Bag Columns.",
		"|cfffac775Sheets Remember Their View:|r each tab can keep its own sections, sort and view. Settings > Sheets.",
	} },
}
WN.MAX_SHOWN = 5   -- releases with a tab (five fit on one row in both skins)
WN.URL = "https://www.curseforge.com/wow/addons/bagsmith/files/all"
-- 440 since 0.14: bullets wrap less, the card is shorter; (1.9.0-beta11, Shweep: "5-10% wider") 476, about 8% more;
-- (1.9.0-beta23, Shweep: "extend What's New about 5-10% in width") 512, about 7.5% more
-- (2.7.0-beta9, Shweep, with two screenshots of the 2.7 card: "scroll fell outside the classics' and moderns' what's new
-- window ... Should we consider a wider window and/or put scroll into the body of the notes"; asked how 2.7 should show,
-- "Wider card") The card is 612 wide (512 before): the notes wrap into fewer lines, so the six items of 2.7 and its note
-- show whole at the height the card has always kept (WN.MAX_BODY). Why 612: worked out from the line breaks in his two
-- screenshots, the 2.7 notes are about 394 tall at 512, about 369 at 572, 358 at 600 (two short of the limit) and 348
-- from 612 to 624, a line to spare. Only his game's own font can say for sure; if it says otherwise the notes scroll,
-- with the bar inside the window (below).
local WIDTH, PAD, LOGO = 612, 16, 32

-- "0.11.0-beta2" -> { 0, 11, 0 }; a beta counts as its release.
local function parse(v)
	local a, b, c = tostring(v or ""):match("^(%d+)%.(%d+)%.?(%d*)")
	if not a then return { 0, 0, 0 } end
	return { tonumber(a), tonumber(b), tonumber(c) or 0 }
end
local function newer(x, y)   -- is x newer than y
	local p, q = parse(x), parse(y)
	for i = 1, 3 do if p[i] ~= q[i] then return p[i] > q[i] end end
	return false
end
WN.Newer = newer
local function base(v) local p = parse(v); return ("%d.%d.%d"):format(p[1], p[2], p[3]) end

-- (1.9.2-beta1, Shweep: "a second set of button under a primary release that each contain the smaller releases") A
-- release and its updates: entries sharing x.y are one tab, its x.y.0 entry (or its oldest) on the tab itself, the
-- others (patches) on a second row under it, newest first. A tab reads as its main entry (v, heading, items).
local function minorOf(v) local p = parse(v); return p[1] * 1000 + p[2] end
local function groups(list)
	local order, by = {}, {}
	for _, e in ipairs(list) do
		local k = minorOf(e.v)
		if not by[k] then by[k] = {}; order[#order + 1] = k end
		table.insert(by[k], e)
	end
	local out = {}
	for _, k in ipairs(order) do
		local list2 = by[k]
		local primary = list2[#list2]
		for _, e in ipairs(list2) do if parse(e.v)[3] == 0 then primary = e end end
		local patches = {}
		for _, e in ipairs(list2) do if e ~= primary then patches[#patches + 1] = e end end
		out[#out + 1] = setmetatable({ primary = primary, patches = patches }, { __index = primary })
	end
	return out
end
WN.Groups = groups

-- Entries not seen yet (newer than seen, up to the running version).
function WN:Unseen()
	local seen, current = BagSmithDB.whatsNewSeen or "0.0.0", ns.version
	local out = {}
	for _, e in ipairs(self.ENTRIES) do
		if newer(e.v, seen) and not newer(e.v, current) then out[#out + 1] = e end
	end
	return out
end
-- The latest entries for the running version, for reopening.
function WN:Latest()
	local out = {}
	for _, e in ipairs(self.ENTRIES) do if not newer(e.v, ns.version) then out[#out + 1] = e end end
	return out
end
-- (1.9.2-beta1, Shweep: "only open the What's New window automatically on primary") main releases not seen yet, newest
-- first: only these open the card on their own; an update never does
function WN:UnseenReleases()
	local seen, out = BagSmithDB.whatsNewSeen or "0.0.0", {}
	for _, g in ipairs(groups(self:Latest())) do if newer(g.primary.v, seen) then out[#out + 1] = g end end
	return out
end
-- (1.9.8-beta2, Shweep: "while we normally don't in this case we should") An update marked opens = true opens the
-- card by itself, once, like a main release: while its release is the newest one, until its notes have been opened.
-- Every other update still waits to be clicked.
function WN:UnseenOpener()
	local newest = groups(self:Latest())[1]
	local seen = BagSmithDB.whatsNewPatchSeen
	for j, p in ipairs(newest and newest.patches or {}) do
		if p.opens and not (type(seen) == "table" and seen[base(p.v)]) then return p, j end
	end
end
function WN:Pending()
	return ns.db and ns.db.whatsNew ~= false and (#self:UnseenReleases() > 0 or self:UnseenOpener() ~= nil)
end
function WN:MarkSeen() BagSmithDB.whatsNewSeen = base(ns.version) end
-- (1.10.0-beta13) A card's bullets for this player: its own, and its reminder when they came here straight from a
-- version older than the one the reminder is from (WN.owed).
WN.owed = {}
function WN:Items(e)
	local r = e and e.remind
	if not (r and self.owed[r.before]) then return e.items end
	local out = {}
	for i, text in ipairs(e.items) do out[i] = text end
	out[#out + 1] = r.text
	return out
end
-- Which reminders are owed, noted at load before anything is marked seen: the last What's New this account closed was
-- older than the release a reminder is from. Nothing is saved: it lasts until the next load, by when the card that
-- carries it has been seen and closed (or is still waiting, and it is noted again).
function WN:NoteReminders()
	self.owed = {}
	local seen = type(BagSmithDB) == "table" and BagSmithDB.whatsNewSeen or nil
	if type(seen) ~= "string" then return end   -- (a first install: nothing was skipped)
	for _, e in ipairs(self.ENTRIES) do
		local r = e.remind
		if r and newer(r.before, seen) and not newer(e.v, ns.version) then self.owed[r.before] = true end
	end
end
-- An update's notes you haven't opened: NEW on its button, for the newest release's updates only (never an old one's)
function WN:PatchNew(e)
	local newest = groups(self:Latest())[1]
	if not (newest and e) then return false end
	local mine = false
	for _, p in ipairs(newest.patches) do if p.v == e.v then mine = true end end
	local seen = BagSmithDB.whatsNewPatchSeen
	return mine and not (type(seen) == "table" and seen[base(e.v)]) or false
end
function WN:MarkPatchSeen(e)
	if not e then return end
	if type(BagSmithDB.whatsNewPatchSeen) ~= "table" then BagSmithDB.whatsNewPatchSeen = {} end
	BagSmithDB.whatsNewPatchSeen[base(e.v)] = true
end
-- NEW on Settings' What's New button: an update you haven't opened, since the button was last clicked
function WN:ButtonNew()
	local newest = groups(self:Latest())[1]
	local last = BagSmithDB.whatsNewButtonSeen or "0.0.0"
	for _, p in ipairs(newest and newest.patches or {}) do if self:PatchNew(p) and newer(p.v, last) then return true end end
	return false
end
function WN:MarkButtonSeen() BagSmithDB.whatsNewButtonSeen = base(ns.version) end
-- Everything up to the running version counts as seen (a first install).
function WN:MarkAllSeen()
	self:MarkSeen(); self:MarkButtonSeen()
	for _, e in ipairs(self:Latest()) do if parse(e.v)[3] > 0 then self:MarkPatchSeen(e) end end
end

------------------------------------------------------------------------
-- The card: created once, reused.
------------------------------------------------------------------------
local card
local function create()
	if card then return card end
	local f = CreateFrame("Frame", "BagSmithWhatsNew", UIParent, "BackdropTemplate")
	if ns.Controller and ns.Controller.WatchWindow then ns.Controller:WatchWindow(f) end   -- (2.5.0-beta5) with a controller
	-- (2.6.0-beta4, Shweep: "when What's New opens, we have focus on that window and the 'Got It' button so a player can
	-- close it easily") with a gamepad, it starts on Got It
	f.ctlFirst = function(fr) return fr.gotIt end
	f:SetSize(WIDTH, 200)
	f:SetFrameStrata("DIALOG")
	f:SetToplevel(true)
	f:SetClampedToScreen(true)
	f:SetMovable(true); f:EnableMouse(true); f:RegisterForDrag("LeftButton")
	f:SetScript("OnDragStart", f.StartMoving)
	-- (2.0.0-beta38) dragged, its place is the player's: WN:Follow leaves it there
	f:SetScript("OnDragStop", function(self) self:StopMovingOrSizing(); self.placed = false end)
	-- The white BagSmith mark beside the title (Modern; Classic shows the portrait).
	f.logo = f:CreateTexture(nil, "ARTWORK")
	f.logo:SetSize(LOGO, LOGO)
	f.logo:SetTexture("Interface\\AddOns\\BagSmith\\Media\\mark128.tga")
	f.logo:SetPoint("TOPLEFT", PAD, -PAD)
	f.title = f:CreateFontString(nil, "OVERLAY", "GameFontNormalLarge")
	f.title:SetPoint("LEFT", f.logo, "RIGHT", 10, 0); f.title:SetPoint("RIGHT", f, "RIGHT", -36, 0); f.title:SetJustifyH("LEFT")
	f.close = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-close.tga", L["Close"], function() WN:Close() end)
	ns.WindowCloseIcon(f.close)   -- (2.0.0-beta19) the larger X every window's close button wears
	f.close:SetSize(22, 22); f.close:SetPoint("TOPRIGHT", -8, -8)
	f.lines = {}
	-- A line under the title saying what the card is.
	f.intro = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.intro:SetJustifyH("LEFT"); f.intro:SetWordWrap(true)
	-- The body (version headings and bullets) scrolls inside the card when the
	-- open release is taller than the body (WN.MAX_BODY, or less on a small
	-- screen). (1.7.0-beta12) With a scrollbar, the same kind as the Loot
	-- Helper's list (Blizzard's, dressed for Classic; hidden when nothing
	-- scrolls); the text narrows to make room for it.
	f.body = CreateFrame("ScrollFrame", "BagSmithWhatsNewBody", f, "UIPanelScrollFrameTemplate")
	f.body.scrollBarHideable = true
	f.content = CreateFrame("Frame", nil, f.body)
	f.content:SetSize(WIDTH, 10)
	f.body:SetScrollChild(f.content)
	-- (1.8.0-beta18) The bullets' "Settings > ..." links: clicking one opens Settings there. The body still drags the card.
	if f.content.SetHyperlinksEnabled then f.content:SetHyperlinksEnabled(true) end
	f.content:EnableMouse(true); f.content:RegisterForDrag("LeftButton")
	f.content:SetScript("OnDragStart", function() f:StartMoving() end)
	f.content:SetScript("OnDragStop", function() f:StopMovingOrSizing() end)
	f.content:SetScript("OnHyperlinkClick", function(_, link) WN.OnLink(link) end)
	f.content:SetScript("OnHyperlinkEnter", function(self, link)
		if ns.HelpTipsOK() and tostring(link):find("^bagsmith:settings:") then
			GameTooltip:SetOwner(self, "ANCHOR_CURSOR"); ns.TipText(GameTooltip, L["Click to go there in Settings"]); GameTooltip:Show()
		end
	end)
	f.content:SetScript("OnHyperlinkLeave", function() GameTooltip:Hide() end)
	f.body:EnableMouseWheel(true)
	f.body:SetScript("OnMouseWheel", function(sf, delta)
		local max = math.max(0, (f.contentH or 0) - (f.bodyH or 0))
		sf:SetVerticalScroll(math.min(max, math.max(0, (sf:GetVerticalScroll() or 0) - delta * 30)))
	end)
	f.dashes, f.dividers = {}, {}
	f.more = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.more:SetJustifyH("LEFT"); f.more:SetWordWrap(true)
	-- A stronger line above the footer (the way to older updates).
	f.footLine = f:CreateTexture(nil, "ARTWORK"); f.footLine:SetTexture("Interface\\Buttons\\WHITE8X8"); f.footLine:SetHeight(2)
	f.tabs, f.seps = {}, {}
	-- The address: shown as one line of text, shortened with "..." if it
	-- doesn't fit (any scale or font), with a copy button beside it. Addons
	-- can't write to the clipboard, so copying swaps in an edit box with the
	-- whole address selected and says to press Ctrl+C (Cmd+C on a Mac); when
	-- that key is pressed it says "Copied!" and returns to the short view.
	local fieldW = WIDTH - PAD * 2 - 30 - 28   -- room for the copy and Discord buttons
	f.field = CreateFrame("Button", nil, f, "BackdropTemplate")
	f.field:SetSize(fieldW, 22)
	f.fieldText = f.field:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.fieldText:SetPoint("LEFT", 6, 0); f.fieldText:SetPoint("RIGHT", -6, 0)
	f.fieldText:SetJustifyH("LEFT"); f.fieldText:SetWordWrap(false)
	f.field:SetScript("OnClick", function() WN:StartCopy() end)
	f.field:SetScript("OnEnter", function(b)
		if ns.HelpTipsOK() then GameTooltip:SetOwner(b, "ANCHOR_TOP"); ns.TipText(GameTooltip, WN.URL, 1, 1, 1); ns.TipLine(GameTooltip, L["Click to copy"], 0.6, 0.6, 0.6); GameTooltip:Show() end
	end)
	f.field:SetScript("OnLeave", function() GameTooltip:Hide() end)
	f.copy = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-copy.tga", L["Copy the address"], function() WN:StartCopy() end)
	f.copy:SetSize(22, 22)
	-- The Discord: an icon (the address shows, ready to copy, like the About page's).
	f.discord = ns.IconButton(f, "Interface\\AddOns\\BagSmith\\Media\\ui-discord.tga", L["Join the BagSmith Discord"], function()
		local link = ns.SettingsPanel and ns.SettingsPanel.LINKS and ns.SettingsPanel.LINKS.discord
		ns.ShowLink("Discord", link and link.url or "https://discord.gg/uYfcHPkcar")
	end)
	f.discord:SetSize(22, 22)
	if f.discord.icon and f.discord.icon.SetVertexColor then f.discord.icon:SetVertexColor(1, 1, 1) end
	f.copyHint = f:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
	f.copyHint:SetJustifyH("LEFT")
	f.copyHint:Hide()
	f.url = CreateFrame("EditBox", nil, f, "InputBoxTemplate")
	f.url:SetSize(fieldW - 6, 20); f.url:SetAutoFocus(false)
	f.url.bsNoTyping = true   -- (2.5.0-beta10) only to copy from: the controller's keyboard passes it over
	f.url:Hide()
	-- Read only: always shows the address, selected for copying.
	f.url:SetScript("OnTextChanged", function(box) if box:GetText() ~= WN.URL then box:SetText(WN.URL) end end)
	f.url:SetScript("OnEditFocusGained", function(box) box:HighlightText() end)
	f.url:SetScript("OnEscapePressed", function(box) box:ClearFocus() end)
	f.url:SetScript("OnEditFocusLost", function() if not f.copied then WN:EndCopy() end end)
	-- Ctrl+C (Cmd+C): the game copies the selection itself; BagSmith just confirms.
	f.url:SetScript("OnKeyDown", function(box, key)
		if key == "C" and ((IsControlKeyDown and IsControlKeyDown()) or (IsMetaKeyDown and IsMetaKeyDown())) then
			f.copied = true
			f.copyHint:SetText(L["Copied!"])
			local token = f.copyToken   -- this copy request only (a newer one keeps its own field)
			C_Timer.After(1.2, function() if f.copyToken ~= token then return end f.copied = nil; box:ClearFocus(); WN:EndCopy() end)
		end
	end)
	f.gotIt = ns.TextButton(f, L["Got It"], 90, function() WN:Close() end)
	f.gotIt:SetHeight(22)
	f.gotIt:SetPoint("BOTTOMRIGHT", -PAD, PAD)
	f.classicSpec = {
		portrait = function() return "Interface\\AddOns\\BagSmith\\Media\\icon.tga" end,
		title = function() return f.title:GetText() end,
		close = function() WN:Close() end,
		hide = { f.title, f.close, f.logo },
		restore = function() ns.Skins:ApplyBackdrop(f) end,
	}
	-- Saved and hidden before registering with the skins: registering repaints
	-- at once, and the game starts every frame shown, so a repaint that asked
	-- for the card before it was saved would build cards endlessly.
	card = f
	f:Hide()
	ns:CloseOnEscape(f, function() WN:Close() end)   -- (1.5.4) Escape closes it and marks it seen, as its close does
	ns:CombatWindow(f)   -- (1.5.6) fades in combat like the bags window
	ns.Skins:Register(f, function(fr)
		ns.Skins:ApplyBackdrop(fr)
		ns.Classic:Dress(fr, fr.classicSpec, ns.Classic.IsOn())
		if fr:IsShown() and fr.entries then WN:Fill(fr.entries) end
	end)
	return f
end
WN.Card = function() return card end

local function pooled(f, list, i, make)
	local x = list[i]
	if not x then x = make(); list[i] = x end
	return x
end
local function line(f, i)
	return pooled(f, f.lines, i, function()
		local s = f.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight")
		s:SetJustifyH("LEFT"); s:SetWordWrap(true)
		return s
	end)
end
local function dash(f, i)
	return pooled(f, f.dashes, i, function()
		local s = f.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight"); s:SetText("-")
		return s
	end)
end
local function divider(f, i)
	return pooled(f, f.dividers, i, function() return f.content:CreateTexture(nil, "ARTWORK") end)
end
-- A faint fill behind every other bullet, like the Settings lists' stripes.
local STRIPE_MODERN, STRIPE_CLASSIC = 0.065, 0.15   -- (Modern 6.5% since rc2: 8.5% was a tad bright)
local function stripe(f, i)
	return pooled(f, f.stripes, i, function()
		local t = f.content:CreateTexture(nil, "BACKGROUND")
		t:SetTexture("Interface\\Buttons\\WHITE8X8")
		return t
	end)
end
-- A very light line between bullets, like the hairlines between settings.
local function sep(f, i)
	return pooled(f, f.seps, i, function()
		local t = f.content:CreateTexture(nil, "ARTWORK")
		t:SetTexture("Interface\\Buttons\\WHITE8X8"); t:SetHeight(1)
		return t
	end)
end
-- A tab per release (BagSmith's choice buttons; Blizzard's red buttons in Classic).
local TAB_H = 22
-- (1.10.0-beta16) Classic: the portrait is 58 px, hanging 5 px left of the window and reaching 51 px down. The tab row
-- starts to its right, under Blizzard's title strip; the first thing at the left edge after it starts 64 down.
local CLASSIC_TAB_X, CLASSIC_TAB_Y, CLASSIC_BELOW_PORTRAIT = 60, 30, 64
local SUB_H = 18   -- (1.9.2-beta1) an update's button, under its release's tab
local SUB_GAP = 6   -- between update buttons, and between their lines (1.9.8-beta3)
local function tab(f, i)
	return pooled(f, f.tabs, i, function()
		local b = ns.TextButton(f, "", 56, function(btn) WN:Select(btn.index) end)
		b:SetHeight(TAB_H)
		return b
	end)
end
local function tabLabel(e)
	local p = parse(e.v)
	if p[3] > 0 then return ("%d.%d.%d"):format(p[1], p[2], p[3]) end
	return ("%d.%d"):format(p[1], p[2])
end
WN.INTRO = L["Highlights from recent major updates."]   -- (no count: fine while fewer than five exist)
WN.CHANGELOG_LINE = L["|cfffac775Previous Updates & Patches:|r See full changelog @ CurseForge:"]
local ITEM_GAP, INDENT, MAX_SCREEN = 6, 10, 0.85
local NOTE_GAP = 22   -- (1.9.8-beta2) the room above an entry's note: set apart from the bullets, a line or two down
WN.NOTE_GAP = NOTE_GAP
-- (2.6.1-beta1, Shweep: "subtext in the what's new card, like an italicized font") A note is set in italics: Inter
-- Italic (Media/Fonts, cut to the same Latin characters as BagSmith's Inter), at the size of the game's small text. The
-- game has no italic face of its own. The file is new with this update, so a game that was running when the update
-- came hasn't seen it until it restarts, and the note stays in the game's own face.
-- (2.7.0-beta10, Shweep on beta9: "somehow we lost the italicized font for 2.7 what's new") The italics were set on
-- the note's own text (its SetFont). On Forever a text is refused a font file the game hasn't drawn yet (false, its face
-- unchanged) until a drawn text has asked for it (Core/Fonts.lua, 1.9.0-beta19), so the note opened in the game's own
-- face and turned italic only after the card had been drawn again a time or two. Nobody saw that while the note opened
-- below the fold (beta8 and before); beta9 shows it at once. Now the note wears a font object of its own, as the Font
-- setting's texts do: a font object takes a file the game hasn't drawn yet, and the texts made from it ask for the file
-- as they draw. No text is given the file itself. The game's own face stays for a client without font objects, a file
-- the client doesn't have (a game that was running when it came), or a refusal.
WN.NOTE_FONT = "Interface\\AddOns\\BagSmith\\Media\\Fonts\\Inter-Italic.ttf"
WN.NOTE_FONT_OBJECT = "BagSmithWhatsNewNoteFont"
function WN.NoteFont()
	if type(CreateFont) ~= "function" then return nil end
	if not (ns.Fonts and ns.Fonts.Usable and ns.Fonts:Usable(WN.NOTE_FONT)) then return nil end
	local game = _G.GameFontHighlightSmall
	local size = 10
	if game and game.GetFont then local _, h = game:GetFont(); size = tonumber(h) or 10 end
	local font = _G[WN.NOTE_FONT_OBJECT]
	if not font then
		font = CreateFont(WN.NOTE_FONT_OBJECT)
		if not (font and font.SetFont) then return nil end
		-- built from scratch, never with CopyFontObject (1.8.0-beta19: a copy can share the game's own font underneath)
		if game and game.GetShadowColor and font.SetShadowColor then font:SetShadowColor(game:GetShadowColor()) end
		if game and game.GetShadowOffset and font.SetShadowOffset then font:SetShadowOffset(game:GetShadowOffset()) end
		if game and game.GetTextColor and font.SetTextColor then font:SetTextColor(game:GetTextColor()) end
	end
	if WN.noteFontSize ~= size then
		local ok, res = pcall(font.SetFont, font, WN.NOTE_FONT, size, "")
		if not ok or res == false then WN.noteFontSize = nil; return nil end   -- (only a refusal: an error, or false; no word at all is a yes)
		WN.noteFontSize = size
	end
	return font
end
function WN.Italic(fs)
	local font = WN.NoteFont()
	if font then fs:SetFontObject(font); return true end
	fs:SetFontObject(GameFontHighlightSmall)   -- (the game's own face, which always shows)
	return false
end
-- (2.7.0-beta10) The italic file may be drawn for the first time as the card opens, and a text can't be sure of its
-- height before its file is there. So the note's height is looked at again once it has been drawn: if it is not what
-- the card was laid out with, the card is laid out once more, on the same page. At most twice for each time a page is
-- opened; a closed card is left alone.
WN.NOTE_LOOKS = { 0, 0.2 }
function WN:WatchNote(f)
	if not (f.noteH and C_Timer and C_Timer.After) then return end
	local function look()
		if not f:IsShown() or not (f.noteH and f.note and f.note:IsShown()) then return end
		if math.abs((f.note:GetStringHeight() or 0) - f.noteH) < 0.5 or (f.noteAgain or 0) >= 2 then return end
		f.noteAgain = (f.noteAgain or 0) + 1
		WN:Fill(f.entries, f.sel, f.sub)
	end
	for _, after in ipairs(WN.NOTE_LOOKS) do C_Timer.After(after, look) end
end
-- (2.6.1-beta1) An entry's picture (art): a button's icon on a faint plate, in the gold the bullets' titles wear, with
-- a line beside it saying where to find it. Under the heading, above the bullets.
local ART, ART_PLATE, ART_TOP, ART_GAP = 32, 40, 6, 10
WN.ART, WN.ART_PLATE = ART, ART_PLATE
WN.ART_COLOR = { 0.98, 0.78, 0.46 }   -- fac775
WN.ART_FALLBACK = "Interface\\AddOns\\BagSmith\\Media\\ui-bagbar.tga"
local function artHeight(captionH) return ART_TOP + math.max(ART_PLATE, captionH or 0) + 2 end
-- (1.7.0-beta12, Shweep) The body is at most this tall (about what the 1.6 release needs), so the card keeps the size
-- players know; a longer release scrolls. BAR_W: the room its scrollbar takes on the right while it scrolls.
WN.MAX_BODY = 360
local BAR_W = 32
-- One release's body height (heading and bullets) at this width, measured without drawing it (so the card can be as
-- tall as the tallest tab).
-- (2.7.0-beta9) Measured with strings made and treated exactly as the ones that are drawn: one for the heading, one for
-- the bullets and the picture's line, one for the note, each a child of the notes' own frame, each only ever wearing its
-- own face. Until now one hidden string on the window did all three, changing face as it went (the heading's, the
-- bullets', the note's italics by SetFont, and back). In Shweep's game that came out shorter than the text then drawn:
-- the card took the 2.7 notes to fit, kept them full width, and the scrollbar showed outside the window.
-- They hold nothing once measured (never a link to click) and are never seen.
local function meter(f, key)
	f.meters = f.meters or {}
	local m = f.meters[key]
	if not m then
		m = f.content:CreateFontString(nil, "OVERLAY", key == "note" and "GameFontHighlightSmall" or key == "head" and "GameFontNormal" or "GameFontHighlight")
		m:SetJustifyH("LEFT"); m:SetWordWrap(true)
		m:SetPoint("TOPLEFT", f.content, "TOPLEFT", 0, 0)
		m:SetAlpha(0)
		f.meters[key] = m
	end
	return m
end
local function measure(f, e, textW)
	local head, item, note = meter(f, "head"), meter(f, "item"), meter(f, "note")
	head:SetFontObject(GameFontNormal); head:SetWidth(textW); head:SetText(e.heading or ("BagSmith " .. tostring(e.v)))
	local y = head:GetStringHeight() + 2
	if e.art then
		item:SetWidth(textW - ART_PLATE - ART_GAP); item:SetText(e.art.caption or "")
		y = y + artHeight(item:GetStringHeight())
	end
	item:SetFontObject(GameFontHighlight); item:SetWidth(textW - INDENT)
	for _, text in ipairs(WN:Items(e)) do item:SetText(WN.Linkify(text)); y = y + ITEM_GAP + item:GetStringHeight() end   -- (the text as drawn, links and all)
	if e.note then WN.Italic(note); note:SetWidth(textW); note:SetText(e.note); y = y + NOTE_GAP + note:GetStringHeight() end
	head:SetText(""); item:SetText(""); note:SetText("")
	return y + 4
end

-- (1.8.0-beta18, Shweep) Directions in a bullet ("Settings > Style > Size") show in soft blue and open Settings right
-- there: the page, scrolled to the heading when the direction names one (or the sub-page it names). The bullets stay
-- plain text; the links are added as they're drawn. A direction naming no page Settings has stays as it is.
WN.LINK_COLOR = "|cff8cc8ff"
local function pageAt(s, i, labels)
	local best
	for _, p in ipairs(labels) do
		local name = p[2]
		if s:sub(i, i + #name - 1) == name and not s:sub(i + #name, i + #name):find("^[%w]") and (not best or #name > #best[2]) then best = p end
	end
	return best
end
function WN.Linkify(text)
	local P = ns.SettingsPanel
	local labels = P and P.PageLabels and P:PageLabels()
	if type(text) ~= "string" or not labels then return text end
	local out, pos = {}, 1
	while true do
		local a, b = text:find("Settings > ", pos, true)
		if not a then break end
		local page = pageAt(text, b + 1, labels)
		if not page then
			out[#out + 1] = text:sub(pos, b); pos = b + 1
		else
			local stop = b + #page[2]
			local key, heading = page[1], ""
			-- " > " and then a sub-page of that page, or a heading (words that start with a capital, or "&")
			if text:sub(stop + 1, stop + 3) == " > " then
				local sub
				for _, p in ipairs(labels) do
					if p[3] == key and text:sub(stop + 4, stop + 3 + #p[2]) == p[2] and not text:sub(stop + 4 + #p[2], stop + 4 + #p[2]):find("^[%w]") then sub = p end
				end
				if sub then
					key, stop = sub[1], stop + 3 + #sub[2]
				else
					local words = text:match("^%u[%w']*", stop + 4)
					if words then
						local j = stop + 4 + #words
						while true do
							local more = text:match("^ [%u&][%w']*", j)
							if not more then break end
							words, j = words .. more, j + #more
						end
						heading, stop = words, j - 1
					end
				end
			end
			out[#out + 1] = text:sub(pos, a - 1)
			out[#out + 1] = ("%s|Hbagsmith:settings:%s:%s|h%s|h|r"):format(WN.LINK_COLOR, key, heading, text:sub(a, stop))
			pos = stop + 1
		end
	end
	out[#out + 1] = text:sub(pos)
	return table.concat(out)
end
-- A direction's link: open Settings on its page (and heading).
function WN.OnLink(link)
	local page, heading = tostring(link or ""):match("^bagsmith:settings:([%w]+):(.*)$")
	if not page or not ns.SettingsPanel then return false end
	return ns.SettingsPanel:Open(page, heading ~= "" and heading or nil)
end

function WN:Select(i)
	if not card or not card.entries or not card.entries[i] then return end
	card.noteAgain = nil
	self:Fill(card.entries, i)
end
-- (1.9.2-beta1) one of the open release's updates; opening it clears its NEW
function WN:SelectPatch(j)
	local g = card and card.entries and card.entries[card.sel]
	local p = g and g.patches and g.patches[j]
	if not p then return end
	self:MarkPatchSeen(p)
	card.noteAgain = nil
	self:Fill(card.entries, card.sel, j)
end

-- entries: the releases with a tab, newest first; sel: the one shown; sub: one of its updates (nil: its own notes).
function WN:Fill(entries, sel, sub)
	local f = create()
	f.entries = entries
	sel = math.max(1, math.min(sel or f.sel or 1, math.max(1, #entries)))
	f.sel = sel
	local patches = entries[sel] and entries[sel].patches or {}
	f.sub = patches[sub or 0] and sub or nil
	local classic = ns.Classic.IsOn()
	local sk = ns.Skins:Current()
	f.title:SetText(L["What's New"])
	-- Classic shows the title in Blizzard's strip, which is only written when
	-- the window is dressed (before this text existed): update it now.
	ns.Classic:Retitle(f, f.title:GetText())
	-- Modern: the logo and title row. Classic: the title sits in Blizzard's
	-- strip and the portrait hangs over the corner.
	-- (1.10.0-beta16, Shweep: "in classic style we waste a ton of space at top", with screenshots) In Classic the tabs
	-- started at the left edge, so they had to sit under the portrait (60 down), with an empty band between the title
	-- strip and them. They now start beside the portrait, just under the strip, and what follows starts where the
	-- portrait ends: about 28 px back for the notes.
	local top = classic and CLASSIC_TAB_Y or (PAD + LOGO + 6)
	local textW = WIDTH - PAD * 2
	-- The tabs: one per release, newest first.
	local x = classic and CLASSIC_TAB_X or PAD
	for i, e in ipairs(entries) do
		local b = tab(f, i)
		b.index = i
		b.label:SetText(tabLabel(e))
		local w = math.max(56, math.ceil(b.label:GetStringWidth()) + 24)
		b:SetWidth(w)
		b:ClearAllPoints(); b:SetPoint("TOPLEFT", f, "TOPLEFT", x, -top)
		if b.SetClassic then b:SetClassic(classic) end
		b:SetActive(i == sel)
		b.tip = e.heading or ("BagSmith " .. tostring(e.v))
		b:Show()
		x = x + w + 6
	end
	for i = #entries + 1, #f.tabs do f.tabs[i]:Hide() end
	if #entries > 0 then top = top + TAB_H + 10 end
	if classic then top = math.max(top, CLASSIC_BELOW_PORTRAIT) end   -- (what follows starts at the left edge, clear of the portrait)
	-- (1.9.2-beta1) the open release's updates, newest first, on a second row; its height kept on every tab (when any
	-- release shown has updates), so switching tabs doesn't jump. An update not opened yet says NEW.
	-- (1.9.8-beta3, Shweep: "all the new tags are causing the patch buttons to go outside the window", eight updates
	-- under 1.9, seven saying NEW) The row wraps: a button, with its NEW, that wouldn't fit starts the next line.
	-- (1.9.8-beta4, Shweep: "reserving those two rows on all of them is a bit much") Every tab keeps room for one line,
	-- as before; a release whose updates need more takes the rest from the room under its own notes (the body starts
	-- that much lower and is that much shorter), so the card and Got It never move. A NEW that was showing when the
	-- card opened keeps its room once clicked: the buttons don't shuffle, and the notes don't shift, while it's open.
	f.subTabs = f.subTabs or {}
	local function subButton(j)
		local b = f.subTabs[j]
		if not b then
			b = ns.TextButton(f, "", 48, function(btn) WN:SelectPatch(btn.index) end)
			b:SetHeight(SUB_H)
			f.subTabs[j] = b
		end
		return b
	end
	local SP = ns.SettingsPanel
	local right = WIDTH - PAD
	local function tagRoom(b) return 4 + ((b.newTag and SP and SP.NewTagWidth and SP.NewTagWidth(b.newTag)) or 30) end
	local anyPatches = false
	for _, g in ipairs(entries) do if g.patches and #g.patches > 0 then anyPatches = true end end
	f.subRoom = f.subRoom or {}
	local sx, row = PAD, 0
	for j, p in ipairs(patches) do
		local b = subButton(j)
		b.index = j
		b.label:SetText(tabLabel(p))
		local w = math.max(48, math.ceil(b.label:GetStringWidth()) + 18)
		b:SetWidth(w)
		if b.SetClassic then b:SetClassic(classic) end
		b:SetActive(j == f.sub)
		b.tip = p.heading or ("BagSmith " .. tostring(p.v))
		local new = WN:PatchNew(p)
		if SP and SP.NewTag then SP.NewTag(b, new, b, w + 4) end
		if new then f.subRoom[p.v] = tagRoom(b) end
		local need = w + (f.subRoom[p.v] or 0)
		if sx > PAD and sx + need > right then row = row + 1; sx = PAD end
		b:ClearAllPoints(); b:SetPoint("TOPLEFT", f, "TOPLEFT", sx, -(top - 4 + row * (SUB_H + SUB_GAP)))
		b.row, b.left, b.need = row, sx, need
		b:Show()
		sx = sx + need + SUB_GAP
	end
	for j = #patches + 1, #f.subTabs do
		f.subTabs[j]:Hide()
		if f.subTabs[j].newTag then f.subTabs[j].newTag:Hide() end
	end
	f.subLines = #patches > 0 and (row + 1) or 0   -- the lines this release's updates take
	local kept = anyPatches and 1 or 0           -- the line every tab keeps room for
	top = top + kept * (SUB_H + SUB_GAP)
	local shift = math.max(0, f.subLines - kept) * (SUB_H + SUB_GAP)   -- this tab's extra lines: its notes start lower
	f.subShift = shift
	-- The intro line, then the body below it.
	f.intro:SetWidth(textW)
	f.intro:SetText(WN.INTRO)
	f.intro:ClearAllPoints(); f.intro:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -(top + shift))
	f.intro:SetTextColor(unpack(sk.muted))
	top = top + f.intro:GetStringHeight() + 10
	-- The body: the selected release's heading, then its bullets with a
	-- hanging indent (wrapped lines line up with the text, not the dash), a
	-- stripe behind every other bullet and a light line between bullets.
	local e = f.sub and patches[f.sub] or entries[sel]
	-- (1.7.0-beta12) The body's height first: as tall as the tallest release, at most WN.MAX_BODY, and never more than
	-- the screen allows (MAX_SCREEN, with the footer). A release taller than that scrolls, laid out narrower beside its
	-- scrollbar; one that fits uses the full width and shows no bar.
	local tallest = 0
	for _, other in ipairs(entries) do
		tallest = math.max(tallest, measure(f, other, textW))
		for _, p in ipairs(other.patches or {}) do tallest = math.max(tallest, measure(f, p, textW)) end   -- (1.9.2-beta1)
	end
	f.more:SetWidth(textW)
	f.more:SetText(WN.CHANGELOG_LINE)
	local footerH = 16 + 2 + 10 + f.more:GetStringHeight() + 4 + 22 + 16 + 12 + 22 + PAD
	local screenH = (UIParent and UIParent:GetHeight()) or 768
	local maxBody = math.max(80, math.min(WN.MAX_BODY, math.floor(screenH * MAX_SCREEN) - top - footerH))
	local bodyH = math.min(tallest, maxBody)
	-- (1.9.8-beta4) this tab's own height: less by its extra lines of update buttons (never less than a few lines)
	local bodyHere = math.max(60, bodyH - shift)
	-- (2.7.0-beta9) Whether it scrolls is decided by the notes as drawn, not by the measure alone. Measured taller than
	-- the body: drawn narrower, beside the bar, as before. Measured to fit and then drawn taller (the measure was short):
	-- the body takes the drawn height if the card's limit allows it, and otherwise the notes are drawn once more, narrower,
	-- beside the bar. So the bar is only ever shown with its room inside the window.
	f.measured = e ~= nil and measure(f, e, textW) or 0
	local scrolling = f.measured > bodyHere
	local fullW = textW
	local contentW, contentH, n, ns2, nsep
	f.stripes = f.stripes or {}
	local lr, lg, lb = sk.line[1], sk.line[2], sk.line[3]
	f.grew = nil
	for _ = 1, 2 do   -- (the notes, drawn: once, or twice when the first came out taller than its measure and the body can't take it)
	contentW = WIDTH - (scrolling and BAR_W or 0)
	textW = contentW - PAD * 2
	f.content:SetSize(contentW, 10)
	local y = 0
	n, ns2, nsep = 0, 0, 0
	if e then
		n = 1
		local h = line(f, n)
		h:SetFontObject(GameFontNormal); h:SetWidth(textW); h:SetText(e.heading or ("BagSmith " .. tostring(e.v)))
		h:SetTextColor(1, 0.82, 0)
		h:ClearAllPoints(); h:SetPoint("TOPLEFT", f.content, "TOPLEFT", PAD, -y); h:Show()
		y = y + h:GetStringHeight() + 2
		-- (2.6.1-beta1) the entry's picture and where to find it
		if e.art then
			local a = f.art
			if not a then
				a = { plate = f.content:CreateTexture(nil, "BACKGROUND"), tex = f.content:CreateTexture(nil, "ARTWORK"),
					caption = f.content:CreateFontString(nil, "OVERLAY", "GameFontHighlight") }
				a.plate:SetTexture("Interface\\Buttons\\WHITE8X8"); a.plate:SetSize(ART_PLATE, ART_PLATE)
				a.tex:SetSize(ART, ART); a.tex:SetPoint("CENTER", a.plate, "CENTER", 0, 0)
				a.caption:SetJustifyH("LEFT"); a.caption:SetWordWrap(true)
				a.caption:SetPoint("LEFT", a.plate, "RIGHT", ART_GAP, 0)
				f.art = a
			end
			if ns.SetIcon then ns.SetIcon(a.tex, e.art.file, WN.ART_FALLBACK) else a.tex:SetTexture(e.art.file) end
			a.tex:SetVertexColor(WN.ART_COLOR[1], WN.ART_COLOR[2], WN.ART_COLOR[3])
			if classic then a.plate:SetVertexColor(0, 0, 0, 0.25) else a.plate:SetVertexColor(1, 1, 1, 0.06) end
			a.caption:SetWidth(textW - ART_PLATE - ART_GAP); a.caption:SetText(e.art.caption or ""); a.caption:SetTextColor(1, 1, 1)
			a.plate:ClearAllPoints(); a.plate:SetPoint("TOPLEFT", f.content, "TOPLEFT", PAD, -(y + ART_TOP))
			a.plate:Show(); a.tex:Show(); a.caption:Show()
			y = y + artHeight(a.caption:GetStringHeight())
		end
		for bi, text in ipairs(WN:Items(e)) do
			n = n + 1
			local s2 = line(f, n)
			s2:SetFontObject(GameFontHighlight); s2:SetTextColor(1, 1, 1); s2:SetWidth(textW - INDENT); s2:SetText(WN.Linkify(text))
			s2:ClearAllPoints(); s2:SetPoint("TOPLEFT", f.content, "TOPLEFT", PAD + INDENT, -(y + ITEM_GAP)); s2:Show()
			local ds = dash(f, n)
			ds:ClearAllPoints(); ds:SetPoint("TOPLEFT", f.content, "TOPLEFT", PAD, -(y + ITEM_GAP)); ds:Show()
			local hText = s2:GetStringHeight()
			if bi > 1 then
				nsep = nsep + 1
				local t = sep(f, nsep)
				t:ClearAllPoints()
				t:SetPoint("TOPLEFT", f.content, "TOPLEFT", PAD - 6, -(y + ITEM_GAP / 2))
				t:SetPoint("TOPRIGHT", f.content, "TOPRIGHT", -(PAD - 6), -(y + ITEM_GAP / 2))
				t:SetVertexColor(lr, lg, lb, 0.45)
				t:Show()
			end
			-- every other bullet, from the heading's first
			if bi % 2 == 1 then
				ns2 = ns2 + 1
				local st = stripe(f, ns2)
				st:ClearAllPoints()
				st:SetPoint("TOPLEFT", f.content, "TOPLEFT", PAD - 6, -(y + ITEM_GAP / 2))
				st:SetPoint("TOPRIGHT", f.content, "TOPRIGHT", -(PAD - 6), -(y + ITEM_GAP / 2))
				st:SetHeight(hText + ITEM_GAP)
				if classic then st:SetVertexColor(0, 0, 0, STRIPE_CLASSIC) else st:SetVertexColor(1, 1, 1, STRIPE_MODERN) end
				st:Show()
			end
			y = y + ITEM_GAP + hText
		end
		-- (1.9.8-beta2, Shweep) an entry's note: under the bullets, set apart, smaller and quieter, no dash or stripe
		if e.note then
			if not f.note then
				f.note = f.content:CreateFontString(nil, "OVERLAY", "GameFontHighlightSmall")
				f.note:SetJustifyH("LEFT"); f.note:SetWordWrap(true)
			end
			f.noteItalic = WN.Italic(f.note)   -- (2.6.1-beta1) in italics
			y = y + NOTE_GAP
			f.note:SetWidth(textW); f.note:SetText(e.note); f.note:SetTextColor(unpack(sk.muted))
			f.note:ClearAllPoints(); f.note:SetPoint("TOPLEFT", f.content, "TOPLEFT", PAD, -y); f.note:Show()
			y = y + f.note:GetStringHeight()
		end
	end
	if f.note and not (e and e.note) then f.note:Hide() end
	if f.art and not (e and e.art) then f.art.plate:Hide(); f.art.tex:Hide(); f.art.caption:Hide() end
	for i = n + 1, #f.lines do f.lines[i]:Hide() end
	for i = ns2 + 1, #f.stripes do f.stripes[i]:Hide() end
	for i = nsep + 1, #f.seps do f.seps[i]:Hide() end
	-- Dashes only beside bullets (the heading shares the line pool but has none).
	for i, d in pairs(f.dashes) do d:SetShown(i >= 2 and i <= n) end   -- sparse: only bullet positions have one
	for _, d in ipairs(f.dividers) do d:Hide() end
	contentH = y + 4
	if scrolling or contentH <= bodyHere then break end
	local room = maxBody - shift
	if contentH <= room then   -- (drawn taller than measured, and the limit has the room: the body is as tall as the notes)
		f.grew = contentH - bodyHere
		bodyHere = contentH; bodyH = math.max(bodyH, bodyHere + shift)
		break
	end
	scrolling = true
	end   -- (the notes, drawn)
	textW = fullW   -- (the footer below uses the card's full width)
	-- A steady size: every release the same height (bodyH, above); the open one scrolls if it's taller.
	f.contentH, f.bodyH = contentH, bodyHere
	f.noteH = (e and e.note and f.note) and f.note:GetStringHeight() or nil   -- (2.7.0-beta10) looked at again once drawn
	self:WatchNote(f)
	f.content:SetSize(contentW, contentH)
	f.body:ClearAllPoints(); f.body:SetPoint("TOPLEFT", f, "TOPLEFT", 0, -(top + shift)); f.body:SetSize(contentW, bodyHere)
	f.body:SetVerticalScroll(0)
	f.scrolls = contentH > bodyHere
	if ns.Classic and ns.Classic.DressScrollBar then ns.Classic:DressScrollBar(f.body, classic) end
	if f.body.ScrollBar then f.body.ScrollBar:SetShown(f.scrolls) end
	y = top + math.max(bodyH, shift + bodyHere)   -- (the same on every tab: the extra lines came out of the body)
	f.footLine:ClearAllPoints(); f.footLine:SetHeight(2)
	f.footLine:SetPoint("TOPLEFT", f, "TOPLEFT", PAD, -(y + 16)); f.footLine:SetPoint("TOPRIGHT", f, "TOPRIGHT", -PAD, -(y + 16))
	if classic then f.footLine:SetVertexColor(0.62, 0.48, 0.25, 0.95) else f.footLine:SetVertexColor(lr, lg, lb, 1) end
	f.footLine:Show()
	y = y + 16 + 2
	f.more:ClearAllPoints(); f.more:SetPoint("TOPLEFT", PAD, -(y + 10))
	y = y + 10 + f.more:GetStringHeight()
	f.fieldText:SetText(WN.URL)
	f.field:ClearAllPoints(); f.field:SetPoint("TOPLEFT", PAD, -(y + 4))
	f.copy:ClearAllPoints(); f.copy:SetPoint("LEFT", f.field, "RIGHT", 6, 0)
	f.discord:ClearAllPoints(); f.discord:SetPoint("LEFT", f.copy, "RIGHT", 6, 0)
	f.url:ClearAllPoints(); f.url:SetPoint("LEFT", f.field, "LEFT", 6, 0)
	f.copyHint:ClearAllPoints(); f.copyHint:SetPoint("TOPLEFT", f.field, "BOTTOMLEFT", 2, -3)
	y = y + 4 + 22 + 16   -- the field, and room for the copy hint under it
	if f.field.SetBackdrop then
		f.field:SetBackdrop({ bgFile = "Interface\\Buttons\\WHITE8x8", edgeFile = "Interface\\Buttons\\WHITE8x8", edgeSize = 1 })
		f.field:SetBackdropColor(0, 0, 0, 0.35)
		f.field:SetBackdropBorderColor(unpack(sk.line))
	end
	f.copyHint:SetTextColor(unpack(sk.muted))
	f:SetHeight(y + 12 + 22 + PAD)
end

-- Copying the address (see the field above).
function WN:StartCopy()
	local f = create()
	f.copied = nil
	f.copyToken = (f.copyToken or 0) + 1
	f.field:Hide()
	f.url:SetText(WN.URL); f.url:Show(); f.url:SetFocus(); f.url:HighlightText()
	f.copyHint:SetText((IsMacClient and IsMacClient()) and L["Press Cmd+C to copy"] or L["Press Ctrl+C to copy"])
	f.copyHint:Show()
end
function WN:EndCopy()
	if not card then return end
	card.url:Hide(); card.field:Show(); card.copyHint:Hide()
end

-- (2.0.0-beta38) The card beside the bags: to their left (WN:Open's place since 2.0.0-beta10) or their right, past the
-- bags' tabs when they stand on that side (in this card's own units).
local function besideBags(f, main, side)
	local W = ns.Window.main
	local past = W.TabsPast and W:TabsPast(side) or 0
	local ms, cs = main.GetEffectiveScale and main:GetEffectiveScale() or 1, f.GetEffectiveScale and f:GetEffectiveScale() or 1
	if past > 0 and cs > 0 then past = past * ms / cs end
	f:ClearAllPoints()
	if side == "right" then f:SetPoint("TOPLEFT", main, "TOPRIGHT", 10 + past, 0)
	else f:SetPoint("TOPRIGHT", main, "TOPLEFT", -10 - past, 0) end
end
WN.BesideBags = besideBags
-- (2.0.0-beta39) A frame's rectangle in the screen's own units (each frame's effective scale over UIParent's: the bags are
-- drawn at BagSmith's Scale), with the factor; nil if it can't be read.
local function screenBox(fr)
	if not (fr and fr.GetLeft and fr.GetRight and fr.GetTop and fr.GetBottom) then return nil end
	if fr.IsRectValid and not fr:IsRectValid() then return nil end
	local l, r, t, b = fr:GetLeft(), fr:GetRight(), fr:GetTop(), fr:GetBottom()
	if not (l and r and t and b) then return nil end
	local ui = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
	local k = ((fr.GetEffectiveScale and fr:GetEffectiveScale()) or ui) / ui
	return l * k, r * k, t * k, b * k, k
end
-- (2.0.0-beta39) The side of the bags with room for a card w wide (screen units), past their tabs on that side: their left
-- where it fits (WN:Open's place since 2.0.0-beta10), else their right; nil for neither, or if the bags can't be read.
local function roomSide(main, w)
	local bl, br, _, _, bk = screenBox(main)
	if not bl then return nil end
	local W = ns.Window.main
	local function past(side) return ((W.TabsPast and W:TabsPast(side)) or 0) * bk end
	if bl - 10 - past("left") - w >= 0 then return "left" end
	if br + 10 + past("right") + w <= UIParent:GetWidth() then return "right" end
	return nil
end
function WN:Open(entries, sel)
	local f = create()
	f.subRoom = nil   -- (1.9.8-beta4) which updates said NEW is noted afresh each time the card opens
	f.noteAgain = nil
	self:Fill(entries, sel)
	-- Beside whatever it was opened from: Settings if that's showing (so the
	-- two don't overlap), otherwise the bags window.
	f:ClearAllPoints()
	local settings = ns.SettingsPanel and ns.SettingsPanel.frame
	local main = ns.Window and ns.Window.main and ns.Window.main.frame
	if settings and settings:IsShown() then f:SetPoint("TOPLEFT", settings, "TOPRIGHT", 10, 0)
	elseif main and main:IsShown() then
		-- (2.0.0-beta39, the beta38 audit's note) the side with room, as WN:Follow takes; the left when neither has room
		local ui = (UIParent.GetEffectiveScale and UIParent:GetEffectiveScale()) or 1
		local fk = ((f.GetEffectiveScale and f:GetEffectiveScale()) or ui) / ui
		besideBags(f, main, roomSide(main, (f:GetWidth() or WIDTH) * fk) or "left")
	else f:SetPoint("CENTER", UIParent, "CENTER", 0, 80) end
	f.placed = true   -- (2.0.0-beta38) BagSmith's place, until the player drags it
	local was = f:IsShown()
	f:Show()
	-- Settings brings itself to the front when shown; the card does the same.
	f:Raise()
	-- (2.6.0-beta4) with a gamepad, the card takes it as it opens: opened with the bags after an update, the bags take the
	-- gamepad a frame after they show (C:Shown), so the card takes it back the game's own way (C:TakeFocus, as the Loot
	-- Helper does), on Got It, then once more a moment later in case the bags took it again
	local C = ns.Controller
	if not was and C and C.enabled and C.TakeFocus then
		C_Timer.After(0, function() C:TakeFocus(f) end)
		C_Timer.After(0.25, function() C:TakeFocus(f) end)
	end
end

-- From Settings or /bs new: the latest notable entries, nothing changes.
-- A tab for each of the last five releases (up to the running version).
function WN:Tabs()
	local list, out = groups(self:Latest()), {}   -- (1.9.2-beta1) a tab per release, its updates under it
	for i = 1, math.min(#list, self.MAX_SHOWN) do out[i] = list[i] end
	return out
end
function WN:ShowLatest()
	self.auto, self.autoOpener = nil, nil   -- (2.0.0-beta36) by hand: Quick Setup leaves it be
	self:Open(self:Tabs(), 1)
	-- (1.9.8-beta3) an update that opens the card and hasn't been read is what it opens on, from Settings too
	local opener, j = self:UnseenOpener()
	if opener then self:SelectPatch(j) end
end

-- (1.9.8-beta3, Shweep) Closing it, by Got It, the X or Escape, also counts every update listed as seen: NEW then
-- means "arrived since you last had this open", so the tags no longer pile up for someone who never clicks them.
function WN:Close()
	self.auto, self.autoOpener = nil, nil   -- (2.0.0-beta36)
	local shown = card and card:IsShown()
	if card then card:Hide() end
	self:MarkSeen()
	if shown then
		for _, e in ipairs(self:Latest()) do if parse(e.v)[3] > 0 then self:MarkPatchSeen(e) end end
	end
end

-- The first bag open after updating.
-- (2.0.0-beta37, the beta36 audit's BS36-01) Not while the card is showing, however it opened: it is already there. With a
-- release unread, every bag-open opened the card again (back on that release's notes, whatever the player had open)
-- and, since beta36, marked it as opened by itself, so Quick Setup put away a card opened by hand.
function WN:Check()
	if card and card:IsShown() then return end
	if not self:Pending() or InCombatLockdown() then return end
	-- (2.0.0-beta35) one window at a time: while Quick Setup is open the card waits for the next time the bags open, and
	-- an enchanter offer showing steps aside for it, unanswered (Core/Disenchant.lua, DE:OfferDue)
	if ns.QuickSetup and ns.QuickSetup.IsOpen and ns.QuickSetup:IsOpen() then return end
	-- (2.0.0-beta17) part of BagSmith was not read (an update with the game running, then a /reload: Core/Init.lua's
	-- load check says so): the card would show what is not there yet, and count as seen. It waits for the restart.
	if ns.LoadCheck and ns.LoadCheck:Incomplete() then return end
	if ns.Disenchant and ns.Disenchant.Withdraw then ns.Disenchant:Withdraw() end   -- (2.0.0-beta35)
	-- Opens on the newest release you haven't seen (the update you just got).
	-- (1.9.2-beta1) on that release's own notes ("we always open on the primary"); its updates are a click away
	local unseen, tabs = self:UnseenReleases(), self:Tabs()
	-- (1.9.8-beta2) an update that opens the card: on its own notes, which counts as opening them (its NEW goes)
	local opener, j = self:UnseenOpener()
	if opener then
		self:Open(tabs, 1)
		self:SelectPatch(j)
		self.auto, self.autoOpener = true, opener   -- (2.0.0-beta36) opened by itself, on this update's notes
		return
	end
	local sel = 1
	for i, e in ipairs(tabs) do if unseen[1] and e.v == unseen[1].v then sel = i end end
	self:Open(tabs, sel)
	self.auto, self.autoOpener = true, nil   -- (2.0.0-beta36) opened by itself
end
-- (2.0.0-beta35) The card is showing (the enchanter offer waits for it).
function WN:IsOpen() return card ~= nil and card:IsShown() and true or false end
-- (2.0.0-beta38, the beta37 audit's BS37-01) The bags opened while the card shows (opened by hand with the bags closed, it
-- stands at the middle of the screen; since beta37 WN:Check leaves a showing card as it is): if it is still where BagSmith
-- put it (WN:Open; not dragged since) and it covers the bags or their tabs (2.0.0-beta39), or stands past the screen's
-- edge, where the game's clamp pulls it over them, it moves beside them, to their left where it fits, else to their right,
-- and stays if neither has room. Only its place changes: its tab, scroll, copy field, and whether it opened by
-- itself are its own. Asked a frame after the bags open, once they have their place and size. True if it moved.
function WN:Follow()
	local f = card
	if not (f and f:IsShown() and f.placed) then return false end
	local main = ns.Window and ns.Window.main and ns.Window.main.frame
	if not (main and main:IsShown()) then return false end
	-- both in the screen's own units (the bags are drawn at BagSmith's Scale)
	local cl, cr, ct, cb = screenBox(f)
	local bl, br, bt, bb = screenBox(main)
	if not (cl and bl) then return false end
	-- (2.0.0-beta39, the beta38 audit's BS38-01) the bags' tabs count, where they show: outside on a side, or below, they
	-- stand past the window's own edge, and a card over them alone covered controls the player needs
	local W = ns.Window.main
	local tl, tr, tt, tb = screenBox(W.tabs and W.tabs.IsShown and W.tabs:IsShown() and W.tabs or nil)
	if tl then bl, br, bt, bb = math.min(bl, tl), math.max(br, tr), math.max(bt, tt), math.min(bb, tb) end
	local w, screenW = cr - cl, UIParent:GetWidth()
	-- not over the bags or their tabs, and on the screen (a card placed past its edge is pulled back over them by the game's
	-- clamp)
	if (cr <= bl or cl >= br or ct <= bb or cb >= bt) and cl >= 0 and cr <= screenW then return false end
	local side = roomSide(main, w)
	if side then besideBags(f, main, side) return true end
	return false
end

-- (2.0.0-beta36, the audit's BS35-03) Quick Setup opening while the card is up because it opened by itself (WN:Check):
-- the card is put away unread (not WN:Close, which marks it seen), so it opens again the next time the bags open after
-- Quick Setup has closed. An update's notes it opened on count as unread again too. One opened by hand stays. True if
-- one was put away.
function WN:Withdraw()
	if not (self.auto and card and card:IsShown()) then return false end
	card:Hide()
	local p = self.autoOpener
	if p and type(BagSmithDB.whatsNewPatchSeen) == "table" then BagSmithDB.whatsNewPatchSeen[base(p.v)] = nil end
	self.auto, self.autoOpener = nil, nil
	return true
end

-- Hidden testing: make the next bag open behave as the first after updating.
function WN:ResetForTesting(skipped)
	-- The newest release for the running version (or, for "skipped", the oldest). (1.9.2-beta1) its main release, not
	-- its newest update: only a main release opens the card, so one step before 1.9.2 (1.9.1) would show nothing
	local list = groups(self:Latest())
	local pick = list[skipped and #list or 1]
	local p = parse(pick and pick.primary.v or ns.version)
	-- One step before that release (never empty, which would count as a first install).
	if p[3] > 0 then p[3] = p[3] - 1 elseif p[2] > 0 then p[2] = p[2] - 1 else p[1] = math.max(0, p[1] - 1) end
	BagSmithDB.whatsNewSeen = ("%d.%d.%d"):format(p[1], p[2], p[3])
	BagSmithDB.whatsNewPatchSeen, BagSmithDB.whatsNewButtonSeen = nil, nil   -- (1.9.2-beta1) the updates' NEW tags too
	self:NoteReminders()   -- (1.10.0-beta13) and what a player updating from there would be reminded of
end

ns:OnSignal("ADDON_READY", function()
	WN:NoteReminders()   -- (1.10.0-beta13) before anything is marked seen
	-- A first install has nothing to compare against: mark this version seen.
	if BagSmithDB.whatsNewSeen == nil then
		WN:MarkAllSeen()   -- (1.9.2-beta1) the updates' notes too
		-- (1.8.0-beta19, after FlareUI) and nothing in Settings is NEW to them either
		if ns.SettingsPanel and ns.SettingsPanel.MarkAllNewSeen then ns.SettingsPanel:MarkAllNewSeen() end
	end
end)
-- Hooked once the bags window exists.
ns:On("PLAYER_ENTERING_WORLD", function()
	local main = ns.Window and ns.Window.main
	if not main or WN.hooked then return end
	WN.hooked = true
	-- Shielded: a failure here is recorded (/bs errors) and never holds up the bags.
	main.frame:HookScript("OnShow", function()
		if not ns.ready then return end
		ns:Guard("What's New", WN.Check, WN)
		-- (2.0.0-beta38, BS37-01) a card showing from before moves off the bags if it covers them, a frame later
		if ns.NextFrame then ns:NextFrame("wn:follow", function() ns:Guard("What's New", WN.Follow, WN) end) end
	end)
end)
