# BagSmith

[![CurseForge](https://img.shields.io/badge/CurseForge-Download-F16436?style=for-the-badge&logo=curseforge&logoColor=white)](https://www.curseforge.com/wow/addons/bagsmith) [![Buy Me a Coffee](https://img.shields.io/badge/Buy_Me_a_Coffee-FFDD00?style=for-the-badge&logo=buymeacoffee&logoColor=black)](https://buymeacoffee.com/shweepy) [![Discord](https://img.shields.io/badge/Discord-Join_the_Community-5865F2?style=for-the-badge&logo=discord&logoColor=white)](https://discord.gg/uYfcHPkcar)

Spreadsheet-style bags for WoW Forever.

BagSmith replaces the game's bags with one window you can arrange your way: everything in a list or a grid of
icons, sorted into sections, searchable, with your bank and your other characters' bags a click away.

**Get it on [CurseForge](https://www.curseforge.com/wow/addons/bagsmith).** This repository is BagSmith's source,
its plugin documentation and its tests. The main branch holds the latest development build; finished versions
are on CurseForge and under this repository's Releases.

## Features

- **List or Icons view**, in a Classic look that matches the game or a flat Modern one.
- **Sections:** items grouped by type, by bag, or all together; sections of your own that you fill by hand or
  with rules, pinned sections, and an optional split of Consumables into Food, Drink, Potions and more.
- **Sorting, Merge Stacks and search,** with filters and saved views as tabs of your own.
- **Your bank and other characters,** including their bags, gold and currencies.
- **Item icons that tell you more:** item level, junk, gear sets, gear upgrades and cooldowns, with Icon Corners
  to choose what shows where, and marks from other addons too.
- **Gamepad support, built in:** turn on the game's 'Controller UI' and your gamepad moves through your bags, your
  bank and every BagSmith window, with prompts that show what each button does.
- **Helpers:** marking and selling junk, a Disenchant Helper for enchanters with Results for what your disenchants
  gave you, and optional auto-confirm for some yes/no boxes, all off until you turn them on.
- **Works with other addons, none required:** auction prices from Auctionator, Blackthornes Tradeskills or
  TradeSkillMaster, gear upgrades from Pawn, Sharpie's Gear Judge or Forever Leveling BiS, and what ItemTree knows
  about your items.
- **Plugins:** a public API for other addons.

## Installing

From CurseForge, or download a release here and put the `BagSmith` folder in your game's `Interface/AddOns`
folder. Then `/bs settings` opens Settings, and `/bs new` shows what's new.

BagSmith Gamepad, the separate gamepad add-on, is retired: gamepad support has been built into BagSmith since
2.5.0. If you still have its `BagSmith_Gamepad` folder, you can delete it.

## For addon authors

Start with [docs/README.md](docs/README.md): adding marks to BagSmith's item icons, writing a plugin, the full API,
and a starter plugin in [BagSmith_ExamplePlugin](BagSmith_ExamplePlugin). The docs and the example plugin are
MIT licensed.

### What you can build

- **Icon marks:** an arrow, a badge or a ring on BagSmith's item icons. No plugin needed.
- **List view columns:** your own text for each item, under a heading the player can sort by. No plugin needed.
- **Auction prices:** register as a price source, and the player can pick your prices for the AH Price column, item
  tooltips and both helpers. No plugin needed.
- **Full plugins:** follow the bags window and what it shows, react to changes, show item tooltips, keep preferences
  per profile, and add an options page under Settings > Plugins and your own `/bs` commands.

The API never performs an item action: it doesn't move, use, sell or delete items.

## Running the tests

BagSmith's tests run outside the game against a mock WoW client. You need Python 3 and the `lupa` package:

    pip install lupa
    python3 tools/run_tests.py                     # everything (a few minutes; several sets at once)
    python3 tools/run_tests.py some_set_tests.lua  # one or more sets, by file name or path

Run them from the repository root (the folder holding `BagSmith/`). `tests/README.md` explains how the sets are
organized. Mock results show the code's behaviour, not the real game client's.

## Translations

BagSmith is in English for now, and other languages show up under Settings > General as they're translated. If you'd
like it in yours, or see a line that could read better, [TRANSLATING.md](TRANSLATING.md) shows how to help. No code
needed.

## Contributing

Pull requests are welcome. Please read [CONTRIBUTING.md](CONTRIBUTING.md) first: ask before changing how BagSmith
behaves for everyone, keep each pull request to one change, and run the tests.

## Support and feedback

- Bugs and requests: open an issue here, or comment on CurseForge.
- Chat: the [BagSmith Discord](https://discord.gg/uYfcHPkcar).
- If BagSmith saves you time: [Buy Me a Coffee](https://buymeacoffee.com/shweepy).

## License

BagSmith is copyright (c) 2026 Shweep, all rights reserved. The plugin docs and the example plugin are MIT
licensed, and the bundled libraries and two toolbar icons keep their own licenses. See [LICENSE](LICENSE).
