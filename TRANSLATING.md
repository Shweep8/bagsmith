# Translating BagSmith

Thank you for helping to translate BagSmith! You don't need any programming experience. BagSmith includes a translation
file for each language the game supports. Each file has the English text on the left and space for your translation on the
right.

You can correct a single line, translate part of a file, or translate all of it.

## Correct a translation

If you find a mistake or a line that sounds unnatural, tell us on the
[BagSmith Discord](https://discord.gg/uYfcHPkcar) or open a
[translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml) on GitHub. Please include:

- the current text
- the text you suggest instead
- where you saw it in BagSmith

## Translate a language

The steps are the same whether you are starting a new language or adding to an existing translation. Before you begin,
tell us which language you plan to work on, either on [Discord](https://discord.gg/uYfcHPkcar) or in a
[translation report](https://github.com/Shweep8/bagsmith/issues/new?template=translation.yml). This prevents two people
from translating the same text.

1. **Open the file for your language.** The files are included in BagSmith 2.8.0 and later. In the folder where your game
   is installed, open `Interface/AddOns/BagSmith/Locales` and find the file for your language:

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

   Use a plain text editor, such as Notepad++ or VS Code. Don't use a word processor, such as Microsoft Word, because it
   can change the quotation marks and make the file unreadable.
2. **Translate a few lines and save the file.** [How to translate a line](#how-to-translate-a-line) explains the format.
3. **Check your translation in the game.** Type `/reload` in the chat window. Then open BagSmith's Settings, go to
   General > Language, select your language, and reload again when BagSmith asks you to. After that, save the file and
   type `/reload` each time you want to see your latest changes.
4. **Send us the file.** Share it on Discord or attach it to a translation report. We'll check it and let you know if
   anything needs to be corrected.

A few things to know before you start:

- **You don't have to translate everything.** Any line you leave empty is shown in English.
- **Keep a backup of your file.** Updating BagSmith replaces the file in the game folder. After an update, copy your
  version back into the folder. New text is shown in English until it is translated.
- **New translations are marked as drafts.** Your language appears in BagSmith's Settings after you translate at least one
  line. It is labeled "draft" until a fluent speaker has reviewed it, and only players who select it will see it.
- **If your language isn't in the table,** contact us and we'll find out whether BagSmith can support it.

## How to translate a line

Each line in the file contains one piece of text from BagSmith:

```lua
L["Language"] = ""
```

Type your translation between the empty quotation marks on the right. Don't change the English text on the left. For
example, in German:

```lua
L["Language"] = "Sprache"
```

This is a good line to translate first because it is easy to find in the game. It is the heading above the language list in
BagSmith's Settings.

### Placeholders and codes

Some lines contain placeholders, which BagSmith replaces with a name or a number, or codes that control how the text is
displayed. Your translation must contain the same placeholders and color codes as the English text.

| Code | Meaning | What to do |
| --- | --- | --- |
| `%s` | BagSmith inserts text here, such as an item name. | Include every `%s` from the English text. |
| `%d` | BagSmith inserts a number here. | Include every `%d` from the English text. |
| `%.1f`, `%.2f`, `%02x` | BagSmith inserts a specially formatted number here. | Copy the code exactly. |
| `%%` | A percent sign (%) | Type `%%` instead of `%`. |
| `\|cffffd100` and `\|r` | The start and end of colored text. The characters after `\|c` vary. | Copy both codes exactly and place them around the same words. |
| `\n` | A line break | Place it where the new line should start. |
| `/bs`, `/reload` | A command that players type | Don't translate it. |

Don't translate the names of addons or people.

### Changing the word order

Placeholders must appear in the same order as in the English text unless you number them. If your language needs a
different order, add a number to each placeholder: `%1$s` is the first placeholder in the English text, `%2$s` is the
second, and so on. For `%d`, write `%1$d` or `%2$d`. For example, in Spanish:

```lua
L["%s has no price for %s yet."] = "Todavía no hay precio para %2$s en %1$s."
```

### Singular and plural

Some lines change depending on a number, such as "1 item" and "5 items". Your file is already set up with the number of
forms your language needs:

- **One form for every number:** there is only one line to translate.
- **Singular and plural:** there are two separate lines. For example, in French:

  ```lua
  L["%d item"] = "%d objet"
  L["%d items"] = "%d objets"
  ```

- **Three or more forms:** one line contains several pairs of quotation marks. Fill in every pair. The notes at the top of
  your file explain which numbers each form is used for.

  ```lua
  L["%d items"] = { "", "", "" }
  ```

### Other details

- **Quotation marks:** if your translation contains quotation marks, use the style that is normal in your language, such as
  « » or „ “. If you need straight quotation marks, type `\"` instead of `"`.
- **Notes after an @ sign:** some lines end with @ and a word, such as `L["Back@slot"]`. The @ and the word after it are a
  note for translators and are never shown in the game, so leave them out of your translation. In this example, the note
  tells you that "Back" is the equipment slot for cloaks. `L["Back"]` without a note is the button that goes back.
- **Abbreviations:** `%dm`, `%dh`, `%dd` and `%dw` mean minutes, hours, days and weeks. `%dg`, `%ds` and `%dc` mean gold,
  silver and copper. Keep the `%d` and replace the letter after it with a short abbreviation in your language. There is
  only enough space for one or two letters.

## Writing style

- Write naturally. Your translation doesn't have to match the English word for word.
- Use the same terms as the game does in your language, for example for the bank, the backpack and soulbound items.
- Keep button labels and column headings about as short as the English text, because space is limited.
- Use the same name for a setting everywhere it is mentioned. To find every mention, search the file for the setting's
  English name.

The names of items, item types and item qualities come from the game, so you don't need to translate them.

## Troubleshooting

- **BagSmith says it couldn't read the language file, or all of the text is in English again.** A quotation mark or comma
  is probably missing from a line you changed recently. Correct the line, save the file, and type `/reload`. If you can't
  find the mistake, send us the file and we'll help.
- **Your language isn't in the list.** Make sure that you have translated at least one line and that the file still has its
  original name, then type `/reload`. If the language is still missing, check for a missing quotation mark or comma.
- **Some text is still in English.** Check whether that line is empty in your file. The What's New window, the output of
  support commands such as `/bs check`, and messages for addon developers are always in English. If you find any other
  text that isn't in the file, please tell us.
- **The text is cut off or doesn't fit.** Send us a screenshot. We can often make more space.

## Credit and terms

We'll credit you in the release notes and in BagSmith's Settings, under About & Support. Tell us which name to use, or let
us know if you prefer not to be named.

By submitting a translation, you agree to the same terms as any other contributor. You confirm that the translation is your
own work, or that you have the right to submit it, and you allow Shweep to use, change and distribute it as part of
BagSmith. For the full terms, see "Licence for contributions" in [CONTRIBUTING.md](CONTRIBUTING.md).

## Using GitHub

If you have a GitHub account, you can edit the file for your language directly on GitHub:

1. Open the file in [BagSmith/Locales](https://github.com/Shweep8/bagsmith/tree/dev/BagSmith/Locales) on the `dev` branch.
2. Select the pencil icon to edit the file.
3. When you're finished, follow GitHub's instructions to open a pull request against the `dev` branch. The file is checked
   automatically.

For more information about pull requests, see [CONTRIBUTING.md](CONTRIBUTING.md).

You can also check the file on your own computer. You need a copy of this repository and
[Python 3](https://www.python.org/downloads/). Run the commands below from the main folder of the repository, and replace
`CODE` with the name of your file without `.lua`, such as `frFR`.

To find mistakes and list the lines that still need a translation:

```bash
python3 tools/locales.py check CODE
```

To add new text from the latest version of BagSmith without losing your translations:

```bash
python3 tools/locales.py update CODE
```
