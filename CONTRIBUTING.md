# Contributing to BagSmith

Thanks for wanting to help. BagSmith is maintained by Shweep, and pull requests are welcome. Here's how they're
handled, so yours gets in smoothly.

**Want BagSmith in your language?** You don't need to know any code. See [TRANSLATING.md](TRANSLATING.md).

## Before you start

- **Ask first for anything that changes BagSmith for everyone**: a default, where a window sits, what a click does, a
  new setting. Open an issue or ask in the [BagSmith Discord](https://discord.gg/uYfcHPkcar), so the approach is
  agreed before you write it. Bug fixes and small polish can go straight to a pull request.
- **One change per pull request**, kept small. Several small pull requests are easier to review and test than one
  large one.

## What to include

- What it changes and why, in a sentence or two.
- How to see it in game: the steps, and a screenshot for anything visual (in both skins, Modern and Classic, where it
  applies).
- That the tests pass: run `python3 tools/run_tests.py` from the repository root (see "Running the tests" in the
  README). Add or adjust a test in `tests/` when it makes sense; the existing sets show how, and `tests/README.md`
  says where a new one goes.

## House style

- **Text players see:** plain and warm, in short sentences.
  - No em or en dashes, no semicolons, and no parentheses to explain things.
  - Say "turn on" or "turn off" for a setting, and "check" or "uncheck" for a box in a list. Never "tick".
  - Name settings exactly as Settings shows them, in Title Case. A help line says what the setting does in a sentence
    or two.
  - Check every line against what the code really does, and don't describe an improvement as if it were new.
  - What's New titles are short and name the benefit, and the line under each says what to do.
- **Words a player sees go through `L`:** `L["Mark as Junk"]`, and `ns.LN("%d item", "%d items", n):format(n)` for
  anything counted, so they can be translated. Write whole sentences, with `%s` and `%d` for the parts that change, and
  never glue pieces of one together. `Core/Locale.lua` says how it works.
- **Code:** follow the file you're in. A few things that have cost us time on this client:
  - Use `HookScript` on frames, not `hooksecurefunc` on a frame's methods (it breaks here).
  - Anchor a window that can move to the screen, not to another frame.
  - Prefer item and spell IDs to names (the game translates names).
  - When the game's answer can't be read, treat it as "no", never as "yes".
  - A new Lua file marks itself read on its first line and goes in `LoadCheck.FILES` (`Core/Init.lua`), as
    `Core/TabIcons.lua` does. A game that was running when an update arrived doesn't read new files until it's
    restarted, and that list is how BagSmith tells the player. A test fails until both are done.
- **No code copied from other addons** unless their licence allows it; say where it came from.

## How a pull request gets in

- Open it against the **`dev`** branch (`main` holds the release that's out now).
- The test suite runs on it automatically; a red check means something to fix before review.
- Shweep reviews it and may ask for changes. Small adaptations (style, a test, an edge case) may
  be made on the way; if it changes much, you'll hear why.
- Once accepted, it's merged into `dev` and ships in the next beta, where it's tested in game, then in the next
  release. Your GitHub name goes in that release's notes.
- **Credit is yours.** Your commits keep your name on `dev`. Each release goes to `main` as one commit, and that
  commit names your pull request and lists you as a co-author, so GitHub shows you among BagSmith's contributors.

## Licence for contributions

BagSmith itself is all rights reserved (see [LICENSE](LICENSE)). You may fork this repository and change the code in
order to propose changes back to it. By opening a pull request, or sending a translation in any other way, you confirm
that the work is your own, or that you have the right to submit it, and you agree that Shweep may use, change and
distribute it as part of BagSmith, under BagSmith's licence now or any licence it has later. Contributions to the plugin
docs (`docs/`) and the example plugin (`BagSmith_ExamplePlugin/`) are under their MIT License.
