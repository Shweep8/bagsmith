# Translating BagSmith

Thank you for wanting BagSmith in your language! You don't need to know any code. A translation is one text file, with
the English on the left and your words on the right.

You can help as much or as little as you like:

- [Fix a line](#fix-a-line) that reads badly or is wrong.
- [Start a new language](#start-a-new-language).
- [Help with a language that's been started](#help-with-a-language-thats-been-started).

## Fix a line

Tell us on the [BagSmith Discord](https://discord.gg/uYfcHPkcar) or in a
[translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml): what the line says now,
what it should say, and where you saw it. That's all.

## Start a new language

1. **Tell us which language**, on [Discord](https://discord.gg/uYfcHPkcar) or in a
   [translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml). We'll make sure nobody
   else is on it already, and send you a copy of BagSmith with an empty file for your language in it.
2. **Install that copy** like any other addon, in place of the BagSmith you have.
3. **Open your language's file.** It's in your game's folder, under `Interface/AddOns/BagSmith/Locales`:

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
4. **Translate a few lines** and save. [How to write a line](#how-to-write-a-line) is just below.
5. **See it in game.** Go to Settings > General > Language, pick your language, and reload when BagSmith asks. After
   that, save the file and type `/reload` whenever you want to see your latest changes.
6. **Send us the file** on Discord, or attach it to a translation report. We check it when it arrives, and tell you if a
   line needs another look.

There's no rush, and you don't have to finish. A line you leave empty shows in English, so a file that's only partly done
already works.

**Keep a copy of your file somewhere else.** Updating BagSmith replaces the one in the game's folder.

Is your language not in the table? Tell us anyway, and we'll find out whether BagSmith can show it.

## Help with a language that's been started

If your language is in the list under Settings > General > Language, its file is in the BagSmith you already have. Say
hello first, so two people don't work on the same lines. Then go on from step 3 above.

A new language says "draft" in that list. It's only used by people who pick it, until someone who speaks the language has
read it through.

## How to write a line

Each phrase is one line, and it looks like this in your file:

```lua
L["Backpack"] = ""
```

Write your translation between the empty quotes, and leave the left side alone. In German, for example, it becomes:

```lua
L["Backpack"] = "Rucksack"
```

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

- **Everything is in English again**, or BagSmith says it was updated while the game was running: a quote or a comma is
  probably missing in a line you just changed. Fix it and `/reload`. If you can't find it, send us the file.
- **One line is still in English:** it's empty in your file, or it's one of the few things that stay in English: the
  What's New window, what support commands such as `/bs check` print, and messages for addon authors. If it's neither,
  tell us, because we missed one.
- **Your language isn't in the list:** exit the game fully and start it again.
- **Words are cut off or don't fit:** send us a screenshot. We can often make room.

## Thanks, and the terms

Tell us the name you'd like to be thanked by. It goes in the release's notes and in Settings > About & Support.

By sending a translation, whichever way, you agree to the same terms as any contribution: it's your own work, and Shweep
may use, change and share it as part of BagSmith. The full wording is under "Licence for contributions" in
[CONTRIBUTING.md](CONTRIBUTING.md).

## If you use GitHub

You can do all of it yourself, without waiting for us to send you a file. You need [Python
3](https://www.python.org/downloads/) and a copy of this repository, on the `dev` branch. Run these from the
repository's main folder, with your language's code from the table above in place of `CODE` (the file's name without
`.lua`).

Start a language. This makes the empty file and adds it to BagSmith:

```bash
python3 tools/locales.py new CODE
```

Look for mistakes, and see what's left to do:

```bash
python3 tools/locales.py check CODE
```

Bring the file up to date after BagSmith has changed. New phrases are added, what you've written is kept, and phrases
that are no longer used move to the end:

```bash
python3 tools/locales.py update CODE
```

To see it in game, copy the `BagSmith` folder over the one in your game's `Interface/AddOns` folder. When you're
ready, open a pull request against `dev`. The same check runs on it by itself, and [CONTRIBUTING.md](CONTRIBUTING.md)
has the details.

New phrases show in English until someone translates them, so there's no need to keep up with every beta. Before a release
is the best time.
