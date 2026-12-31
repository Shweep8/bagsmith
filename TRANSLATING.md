# Translating BagSmith

Thank you for wanting BagSmith in your language! You don't need to know any code. BagSmith comes with a file for every
language the game has, with the English on the left and room for your words on the right.

You can help as much or as little as you like: fix one line, translate a few, or do them all.

## Fix a line

Tell us on the [BagSmith Discord](https://discord.gg/uYfcHPkcar) or in a
[translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml): what the line says now,
what it should say, and where you saw it. That's all.

## Translate your language

It works the same whether you're the first one to start a language or you're helping with one. Say hello first, on
[Discord](https://discord.gg/uYfcHPkcar) or in a
[translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml), so two people don't
translate the same lines.

1. **Open your language's file.** You have it already, if your BagSmith is 2.8.0 or newer. It's in your game's folder,
   under `Interface/AddOns/BagSmith/Locales`:

   | Language | File |
   | --- | --- |
   | Brazilian Portuguese | `ptBR.lua` |
   | French | `frFR.lua` |
   | German | `deDE.lua` |
   | Korean | `koKR.lua` |
   | Latin American Spanish | `esMX.lua` |
   | Russian | `ruRU.lua` |
   | Simplified Chinese | `zhCN.lua` |
   | Spanish | `esES.lua` |
   | Traditional Chinese | `zhTW.lua` |

   Use a plain text editor, such as Notepad++ or VS Code. Word and programs like it change the quotes, and the file
   stops working.
2. **Translate a few lines** and save. [How to write a line](#how-to-write-a-line) is just below.
3. **See it in game.** Type `/reload`, pick your language under Settings > General > Language, and reload when BagSmith
   asks. From then on, save the file and type `/reload` whenever you want to see your latest changes.
4. **Send us the file** on Discord, or attach it to a translation report. We check it when it arrives, and tell you if a
   line needs another look.

There's no rush, and you don't have to finish. A line you leave empty shows in English, so a file that's only partly done
already works.

**Keep a copy of your file somewhere else.** Updating BagSmith replaces the one in the game's folder. Put yours back
after an update, and anything new shows in English until it's translated.

A language shows up in Settings once its file has a line in it. It says "draft" there, and only people who pick it get
it, until someone who speaks the language has read it through.

Is your language not in the table? Tell us anyway, and we'll find out whether BagSmith can show it.

## How to write a line

Each phrase is one line, and it looks like this in your file:

```lua
L["Language"] = ""
```

Write your translation between the empty quotes, and leave the left side alone. In German, for example, it becomes:

```lua
L["Language"] = "Sprache"
```

This one is a good first line: it's the title right above the list where you pick your language.

### Keep these as they are

| You see | What it is | What to do |
| --- | --- | --- |
| `%s` `%d` | BagSmith puts a name or a number here | Keep every one |
| `%%` | A percent sign | Write `%%` too |
| `\n` | Starts a new line | Keep it where it helps |
| `\|cffffd100` ... `\|r` | Colors the words in between | Keep both, around the same words |
| `\|T` ... `\|t` | A small picture | Keep all of it |
| `/bs` | A command to type | Keep it |

Names of addons and people stay as they are too.

### When the order is different

If your language needs the names or numbers in another order, number them. `%1$s` is the first one in the English, and
`%2$s` is the second. In Spanish:

```lua
L["%s has no price for %s yet."] = "Todavía no hay precio para %2$s en %1$s."
```

### Lines that count something

Your file already has room for as many forms as your language needs.

- **Two forms**, one for 1 and one for more, are two lines. In French:

  ```lua
  L["%d item"] = "%d objet"
  L["%d items"] = "%d objets"
  ```

- **One form** for every number is a single line, like any other.
- **More than two forms** are several pairs of quotes in one line. Fill in all of them. The top of your file says which
  numbers each one is for.

  ```lua
  L["%d items"] = { "", "", "" }
  ```

### Small things you may run into

- **Quotes inside your text:** use your language's own, such as « » or „ “. If you need a plain `"`, write `\"`.
- **An @ and a word at the end**, as in `L["Back@slot"]`, is a hint for you and never shows. This one is the slot a cloak
  goes in, and `L["Back"]` is the button.
- **Very short ones:** `%dm`, `%dh`, `%dd` and `%dw` are minutes, hours, days and weeks. `%dg`, `%ds` and `%dc` are gold,
  silver and copper. There's only room for a letter or two.

## Making it read well

- Write the way you'd tell a friend. Short and plain is better than word for word.
- Use the words your game uses for things like the bank, the backpack or a soulbound item. Item names, item types and
  rarities already come from the game, so you won't find those in the file.
- Keep buttons and column titles about as short as the English. There's little room there.
- Call a setting by the same name everywhere. Search the file for its English name to find the other places.

## If something looks wrong

- **BagSmith says it couldn't read your file**, or everything is in English again: a quote or a comma is probably missing
  in a line you just changed. Fix it and type `/reload`. If you can't find it, send us the file.
- **One line is still in English:** it's empty in your file, or it's one of the few things that stay in English: the
  What's New window, what support commands such as `/bs check` print, and messages for addon authors. If it's neither,
  tell us, because we missed one.
- **Your language isn't in the list:** check that at least one line is filled in and the file is saved under the same
  name, then type `/reload`. If it still isn't there, look for a missing quote or comma.
- **Words are cut off or don't fit:** send us a screenshot. We can often make room.

## Thanks, and the terms

Tell us the name you'd like to be thanked by. It goes in the release's notes and in Settings > About & Support.

By sending a translation, whichever way, you agree to the same terms as any contribution: it's your own work, and Shweep
may use, change and share it as part of BagSmith. The full wording is under "Licence for contributions" in
[CONTRIBUTING.md](CONTRIBUTING.md).

## If you use GitHub

You can change the file right on GitHub: open it in [BagSmith/Locales](https://github.com/Shweep8/bagsmith/tree/dev/BagSmith/Locales),
press the pencil, and GitHub walks you through opening a pull request. Pull requests go against the `dev` branch, and the
file is checked by itself when you open one. [CONTRIBUTING.md](CONTRIBUTING.md) has the details.

With a copy of the repository and [Python 3](https://www.python.org/downloads/), you can run the same check yourself, from
the repository's main folder. Put your language's code (the file's name without `.lua`) in place of `CODE`.

Look for mistakes, and see what's left to do:

```bash
python3 tools/locales.py check CODE
```

Add the phrases that are new in BagSmith. Everything you've written is kept:

```bash
python3 tools/locales.py update CODE
```
