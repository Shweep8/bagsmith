# Translating BagSmith

Thank you for wanting BagSmith in your language. You don't need to know any code: a translation is one text file, with
the English on the left and your words on the right. You can do all of it, part of it, or fix a single line.

## The quick way: fix or suggest a line

Seen a translation that reads badly, or a word that's wrong? Open a
[translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml), or say so in the
[BagSmith Discord](https://discord.gg/uYfcHPkcar). Tell us what it says now and what it should say.

## Before you start a language

Say hello first, in an issue or on Discord, so two people don't translate the same thing. We can also make the file for
you and send it over, which saves you the first step below.

If someone has made a draft of your language already, you can correct that instead of starting from nothing. A draft
shows as "draft" in the list of languages, and nobody gets one without choosing it.

## The file

**The language is there already?** Then its file is in the addon you have installed, and you can write in it right there:
`Interface/AddOns/BagSmith/Locales/ruRU.lua` in your game's folder, for Russian. Pick your language in Settings >
General > Language, and type `/reload` whenever you've changed something. Keep a copy of the file somewhere else too,
because the next update of BagSmith puts its own in that place.

Each language has its own file in `BagSmith/Locales`, named after the game's code for it: `deDE` German, `esES` Spanish,
`esMX` Latin American Spanish, `frFR` French, `koKR` Korean, `ptBR` Brazilian Portuguese, `ruRU` Russian, `zhCN`
Simplified Chinese and `zhTW` Traditional Chinese.

To make a new one, run this from the repository's main folder. It needs [Python 3](https://www.python.org/downloads/)
and nothing else.

```bash
python3 tools/locales.py new ruRU
```

Open the file in any text editor that saves as UTF-8, such as Notepad++ or VS Code. Each phrase is one line:

```lua
L["Mark as Junk"] = ""
```

Write your translation between the empty quotes, and leave the left side as it is:

```lua
L["Mark as Junk"] = "Пометить как хлам"
```

A line you leave empty shows in English. So there's no rush, and a file that's half done already works.

## What to keep

**Placeholders.** `%s` and `%d` are where BagSmith puts a name or a number. Keep every one of them. If your language
needs them in another order, number them:

```lua
L["%d items in %s"] = "%2$s: %1$d Gegenstände"
```

**Percent signs.** Where the English has `%%`, write `%%` too. It shows as one %.

**Colors and pictures.** Codes such as `|cffffd100`, `|r` and `|T...|t` color a word or draw a picture. Keep them around
the same words.

**Line breaks.** `\n` starts a new line. Keep it where it helps.

**Quotes.** A `"` inside your text is written `\"`. If your language has its own quotation marks, such as « » or „ “, use
those, and you won't need it.

**Names after an @.** In `L["Back@slot"]` the part from the @ on is a hint for you and never shows. This one is the slot
your cloak goes in, and `L["Back"]` is the button.

**Short ones with a number.** `%dm`, `%dh`, `%dd` and `%dw` are minutes, hours, days and weeks in the Age column, where
there's only room for a letter or two. `%dg`, `%ds` and `%dc` are gold, silver and copper.

**Names of addons and people**, and commands such as `/bs`, stay as they are.

## Counting

English has two forms, "1 item" and "5 items", so most languages have two lines for it:

```lua
L["%d item"] = "%d Gegenstand"
L["%d items"] = "%d Gegenstände"
```

Russian has three, and they go in one line, in the order for 1, for 2, and for 5:

```lua
L["%d items"] = { "%d предмет", "%d предмета", "%d предметов" }
```

Korean and Chinese have one.

## Words that read well

- Use the game's own words for the game's own things: what your game calls the bank, the backpack, a vendor or a
  soulbound item. Item names, item types and rarities already come from the game.
- Write the way you'd tell a friend. Short and plain is better than word for word.
- Try to stay close to the length of the English on buttons and column titles. There's little room there.
- Call each setting by one name everywhere. Search the file for a setting's English name to find the other places.

## Check it, and see it in game

This finds broken lines and missing placeholders, and says what's left to do:

```bash
python3 tools/locales.py check ruRU
```

To see it in game, copy your `BagSmith` folder over the one in your game's `Interface/AddOns` folder, type `/reload`,
and pick your language in Settings > General > Language. If it isn't in the list, exit the game fully and start it
again. Each time you change the file, copy it over and type `/reload`.

## Send it

- **On GitHub:** open a pull request against the `dev` branch. The same check runs on it by itself.
  [CONTRIBUTING.md](CONTRIBUTING.md) has the details.
- **Not on GitHub:** send the file on [Discord](https://discord.gg/uYfcHPkcar), or attach it to a
  [translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml). We'll add it for you.

Tell us the name you'd like to be thanked by. It goes in the release's notes and in Settings > About & Support.

By sending a translation, whichever way, you agree to the same terms as any contribution: it's your own work, and Shweep
may use, change and share it as part of BagSmith. The full wording is under "Licence for contributions" in
[CONTRIBUTING.md](CONTRIBUTING.md).

## When BagSmith changes

New features bring new phrases, and they show in English until they're translated. This adds them to your file, keeps
everything you've written, and moves phrases BagSmith no longer uses to the end:

```bash
python3 tools/locales.py update ruRU
```

There's no need to keep up with every beta. Before a release is the best time.

## What stays in English

The What's New window, what support commands such as `/bs check` print, and the pages for addon authors.
