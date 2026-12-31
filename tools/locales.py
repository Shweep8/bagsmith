#!/usr/bin/env python3
"""BagSmith's translations: make a language's file, bring it up to date, and check it. Needs nothing but Python 3.
Run from the repository root. TRANSLATING.md is the guide for translators; how the addon uses the files is at the top
of BagSmith/Core/Locale.lua.

    python3 tools/locales.py update        # after BagSmith changed, every language: new phrases added, translations kept,
                                           # old ones set aside
    python3 tools/locales.py update CODE   # one of them
    python3 tools/locales.py check         # every language: mistakes, and how much is done
    python3 tools/locales.py check CODE    # one of them, with what's left to translate
    python3 tools/locales.py phrases       # every phrase BagSmith can show in another language
    python3 tools/locales.py new CODE      # make the file of a language that has none: BagSmith/Locales/CODE.lua

CODE is the game's code for the language, such as deDE, koKR or ptBR; without one, new lists them all. A phrase is one
line, the English on the left and the translation on the right:

    L["Language"] = "Sprache"

check refuses what would break or mislead in game: a line that can't be read, a phrase given twice, and a %s, %d or
color code that is missing, added or out of order. What isn't translated yet, or belongs to a phrase BagSmith no longer
uses, is only reported: it shows in English, or not at all. Exit status 1 when something is refused.
"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
ADDON = os.path.join(ROOT, "BagSmith")
FOLDER = os.path.join(ADDON, "Locales")
TOC = os.path.join(ADDON, "BagSmith.toc")
INIT = os.path.join(ADDON, "Core", "Init.lua")

# The languages the game comes in: what each calls itself, and in English.
LANGUAGES = {
    "deDE": ("Deutsch", "German"), "esES": ("Español", "Spanish"), "esMX": ("Español (Latinoamérica)", "Latin American Spanish"),
    "frFR": ("Français", "French"), "itIT": ("Italiano", "Italian"), "koKR": ("한국어", "Korean"),
    "ptBR": ("Português (Brasil)", "Brazilian Portuguese"), "ruRU": ("Русский", "Russian"),
    "zhCN": ("简体中文", "Simplified Chinese"), "zhTW": ("繁體中文", "Traditional Chinese"),
}
# How many forms a counted thing takes ("1 item", "5 items"), where it isn't two; Locale.PLURAL in Core/Locale.lua picks
# one, and the words say when each is used.
FORMS = {
    "ruRU": ["1, 21, 31", "2, 3, 4, 22", "5, 11, 20, 0"],
    "koKR": ["any number"], "zhCN": ["any number"], "zhTW": ["any number"],
}
# What each file's phrases are about, for the headings in a language's file.
ABOUT = {
    "SettingsPanel.lua": "Settings", "QuickSetup.lua": "Quick Setup", "View.lua": "The bags and bank windows",
    "ViewList.lua": "List view", "Buttons.lua": "Item buttons", "SectionsUI.lua": "Menus, moving items and sections",
    "SectionEditor.lua": "The custom section window", "RuleList.lua": "Rules for a custom section", "Popups.lua": "Small windows",
    "IconPicker.lua": "The icon picker", "BagBar.lua": "The bag bar", "Bank.lua": "The bank", "BindBar.lua": "Bind to Action Bar",
    "Drawer.lua": "Currencies", "Drop.lua": "Dropping and stacking items", "Minimap.lua": "The minimap button",
    "WhatsNew.lua": "The What's New window's buttons", "Window.lua": "The bags window", "Options.lua": "The game's own options",
    "Disenchant.lua": "The Disenchant Helper", "MakeRoom.lua": "The Loot Helper", "Junk.lua": "Junk and selling",
    "Controller.lua": "Gamepad", "KeyBinds.lua": "Key bindings", "GearSets.lua": "Gear sets", "Why.lua": "Why an item is kept",
    "Slash.lua": "Slash commands", "Settings.lua": "Columns and choices", "Classify.lua": "Kinds of items",
    "Prompts.lua": "Accidental clicks", "SwapHint.lua": "Swapping bags", "BagSorting.lua": "Bag sorting",
}

# ---------------------------------------------------------------------------------------------------------------------
# Reading Lua
# ---------------------------------------------------------------------------------------------------------------------
TOKEN = re.compile(r'''(?P<comment>--\[(?P<a>=*)\[.*?\](?P=a)\]|--[^\n]*)|(?P<long>\[(?P<b>=*)\[.*?\](?P=b)\])
    |(?P<string>"(?:[^"\\\n]|\\.)*"|'(?:[^'\\\n]|\\.)*')|(?P<name>[A-Za-z_]\w*)|(?P<space>\s+)|(?P<other>.)''', re.S | re.X)
ESCAPES = {"n": "\n", "t": "\t", "r": "\r", "\\": "\\", '"': '"', "'": "'", "\n": "\n"}


def unquote(literal):
    """The text a Lua string literal stands for."""
    body = literal[1:-1]
    if "\\" not in body:
        return body
    raw, at = bytearray(), 0
    while at < len(body):
        if body[at] != "\\":
            raw += body[at].encode("utf-8"); at += 1
            continue
        number = re.match(r"\d{1,3}", body[at + 1:])
        if number:
            raw.append(int(number.group()) & 255); at += 1 + len(number.group())
        else:
            raw += ESCAPES.get(body[at + 1], body[at + 1]).encode("utf-8"); at += 2
    return raw.decode("utf-8", "replace")


def quote(text):
    return '"' + text.replace("\\", "\\\\").replace('"', '\\"').replace("\n", "\\n") + '"'


def read(path):
    with open(path, encoding="utf-8-sig", newline="") as f:
        return f.read().replace("\r\n", "\n")


def source_files():
    """BagSmith's own files, in the order the game reads them."""
    out = []
    for line in read(TOC).split("\n"):
        line = line.strip()
        if line.endswith(".lua") and not line.startswith(("#", "Libs\\", "Locales\\")):
            out.append(line.replace("\\", "/"))
    return out


class Phrase:
    """One phrase: its English, and the first file and line it's in. one: a counted phrase's English for a single one
    ("%d item" for "%d items"); single: it is such a one itself; alone: it is also used without counting."""
    def __init__(self, text, where, line):
        self.text, self.where, self.line, self.one, self.single, self.alone = text, where, line, None, False, False


def phrases():
    """Every phrase that can be translated, in the order the files use them: { English: Phrase }."""
    found, problems = {}, []

    def add(text, where, line, alone=True):
        p = found.setdefault(text, Phrase(text, where, line))
        p.alone = p.alone or alone
        return p

    for name in source_files():
        tokens = []
        text = read(os.path.join(ADDON, name))
        line = 1
        for m in TOKEN.finditer(text):
            kind = "comment" if m.group("comment") else "space" if m.group("space") else "string" if m.group("string") else "long" if m.group("long") else "code"
            if kind not in ("comment", "space"):
                tokens.append((kind, m.group(0), line))
            line += m.group(0).count("\n")

        def at(i):
            return tokens[i] if 0 <= i < len(tokens) else ("", "", 0)
        for i, (kind, value, line) in enumerate(tokens):
            if kind != "string":
                continue
            before, second = at(i - 1)[1], at(i - 2)[1]
            if before == "[" and second == "L" and at(i + 1)[1] == "]":
                add(unquote(value), name, line)                                            # L["..."]
            elif before == "Mark" or (before == "(" and second == "Mark"):
                add(unquote(value), name, line)                                            # ns.Mark("...")
            elif before == "(" and second == "LN":                                         # ns.LN("one", "many", n)
                if at(i + 1)[1] != "," or at(i + 2)[0] != "string" or at(i + 3)[1] != ",":
                    problems.append("%s:%d: ns.LN needs its two phrases written out" % (name, line))
                    continue
                one, many = unquote(value), unquote(at(i + 2)[1])
                first, p = add(one, name, line, False), add(many, name, line, False)
                if places(one)[0] != places(many)[0]:
                    problems.append("%s:%d: the two phrases of an ns.LN have different placeholders" % (name, line))
                p.one, first.single = one, True
    return found, problems


# ---------------------------------------------------------------------------------------------------------------------
# Reading a language's file
# ---------------------------------------------------------------------------------------------------------------------
STRING = r'"(?:[^"\\]|\\.)*"'
LINE = re.compile(r'^L\[\s*(%s)\s*\]\s*=\s*(%s|\{\s*%s(?:\s*,\s*%s)*\s*,?\s*\})\s*;?\s*(?:--.*)?$' % (STRING, STRING, STRING, STRING))
END_OF_HEAD = "if not L then return end"


class Entry:
    def __init__(self, line, value):
        self.line, self.value = line, value      # value: a string, or a list of forms

    @property
    def done(self):
        return all(self.value) if isinstance(self.value, list) else bool(self.value)


def read_language(code):
    """The file's head, its entries { English: Entry }, and what's wrong with its lines."""
    path = os.path.join(FOLDER, code + ".lua")
    lines = read(path).split("\n")
    problems, entries, head = [], {}, []
    if END_OF_HEAD not in lines:
        return lines, entries, ['line 1: the start of the file was changed. It has to hold the line "%s"' % END_OF_HEAD]
    split = lines.index(END_OF_HEAD) + 1
    head = lines[:split]
    if not re.search(r'ns\.Language\("%s"' % code, "\n".join(head)):
        problems.append('line 1: the start of the file has to say ns.Language("%s", ...)' % code)
    for number, raw in enumerate(lines[split:], split + 1):
        line = raw.strip()
        if not line or line.startswith("--"):
            continue
        m = LINE.match(line)
        if not m:
            problems.append('line %d: can\'t be read. It should look like  L["English"] = "Translation"  with every " in its place, and \\" for one inside the text\n        %s' % (number, line[:140]))
            continue
        key, value = unquote(m.group(1)), m.group(2)
        value = [unquote(s) for s in re.findall(STRING, value)] if value.startswith("{") else unquote(value)
        if key in entries:
            problems.append('line %d: "%s" is already translated on line %d' % (number, short(key), entries[key].line))
            continue
        entries[key] = Entry(number, value)
    return head, entries, problems


ASIDE = "-- No longer used by BagSmith, kept in case a phrase only changed a little. Safe to delete."


def set_aside(code):
    """The translations an earlier update set aside at the end of the file, { English: Entry }: kept by the next ones,
    and used again when BagSmith goes back to the phrase."""
    lines, out = read(os.path.join(FOLDER, code + ".lua")).split("\n"), {}
    if ASIDE not in lines:
        return out
    at = lines.index(ASIDE) + 1
    for number, raw in enumerate(lines[at:], at + 1):
        m = LINE.match(raw.strip()[2:].strip()) if raw.strip().startswith("--") else None
        if m:
            value = m.group(2)
            out[unquote(m.group(1))] = Entry(number, [unquote(s) for s in re.findall(STRING, value)] if value.startswith("{") else unquote(value))
    return out


# ---------------------------------------------------------------------------------------------------------------------
# Checking
# ---------------------------------------------------------------------------------------------------------------------
PLACE = re.compile(r"%(?:(\d)\$)?([-+#0]*\d*(?:\.\d+)?[sdfgiuxXcq])|(%%)")
CODES = re.compile(r"\|c[0-9a-fA-F]{8}|\|r|\|T.*?\|t|\|A.*?\|a|\|H.*?\|h|\|h")


def short(text, most=70):
    text = text.replace("\n", "\\n")
    return text if len(text) <= most else text[:most - 3] + "..."


def places(text):
    """The placeholders in order, [(number or None, kind)], and what is left of the text without them."""
    out = [(int(m.group(1)) if m.group(1) else None, m.group(2)) for m in PLACE.finditer(text) if not m.group(3)]
    return out, PLACE.sub("", text)


def compare(english, translation):
    """What is wrong with a translation, in words, or None."""
    wanted, _ = places(english)
    given, rest = places(translation)
    if wanted or "%%" in english:
        if "%" in rest:
            return "has a % that isn't one of the English line's. Write a percent sign as %%"
    elif "%" in translation and "%" not in english:
        return "has a % and the English doesn't. Say it in words"
    kinds = [k for _, k in wanted]
    named = lambda ks: ", ".join("%" + k for k in ks) or "none"
    if any(n for n, _ in given):
        if not all(n for n, _ in given):
            return "numbers some of its placeholders (%1$s) and not others. Number them all or none"
        if sorted(n for n, _ in given) != list(range(1, len(kinds) + 1)):
            return "has to use each placeholder once, numbered 1 to %d" % len(kinds)
        for n, k in given:
            if kinds[n - 1] != k:
                return "has %%%d$%s where the English line's number %d is %%%s" % (n, k, n, kinds[n - 1])
    elif [k for _, k in given] != kinds:
        if sorted(k for _, k in given) == sorted(kinds):
            return "has its placeholders in another order (%s, not %s). To change the order, number them: %%1$s, %%2$d" % (named([k for _, k in given]), named(kinds))
        return "has to have the same placeholders as the English: %s, not %s" % (named(kinds), named([k for _, k in given]))
    if sorted(CODES.findall(english)) != sorted(CODES.findall(translation)):
        return "has to have the same color and picture codes (|cff..., |r, |T...|t) as the English"
    return None


def forms_of(code):
    return FORMS.get(code, ["1", "any other number"])


def check(code, found):
    """(problems, notes, done, all) for one language."""
    _, entries, problems = read_language(code)
    counted = forms_of(code)
    unused = []
    for key, e in entries.items():
        p = found.get(key)
        if not p:
            unused.append((e.line, key))
            continue
        if isinstance(e.value, list):
            if not p.one:
                problems.append('line %d: "%s" takes one translation, not a list' % (e.line, short(key))); continue
            if len(e.value) != len(counted):
                problems.append('line %d: "%s" takes %d forms (%s), not %d' % (e.line, short(key), len(counted), "; ".join(counted), len(e.value))); continue
        for form in (e.value if isinstance(e.value, list) else [e.value]):
            wrong = form and compare(key, form)
            if wrong:
                problems.append('line %d: the translation of "%s" %s\n        %s' % (e.line, short(key), wrong, short(form, 140)))
    asked = [p for p in found.values() if wants(code, p)]
    left = [p for p in asked if not (p.text in entries and entries[p.text].done)]
    return problems, unused, left, len(asked)


def wants(code, p):
    """Whether a language's file has a line for this phrase. "%d item" has none where a counted phrase doesn't take two
    forms: it is one of those listed under "%d items"."""
    return len(forms_of(code)) == 2 or not p.single or p.alone or p.one is not None


# ---------------------------------------------------------------------------------------------------------------------
# Writing
# ---------------------------------------------------------------------------------------------------------------------
def head_of(code):
    name, english = LANGUAGES[code]
    counted = forms_of(code)
    more = []
    if len(counted) > 2:
        more = ["-- A phrase that counts something takes %d forms, { \"\", \"\", \"\" }, in this order: for %s." % (len(counted), "; for ".join(counted))]
    return ["-- BagSmith in %s. Write your words between the empty quotes on the right, save, and type /reload in the game." % english,
            "-- Once a line is filled in, you can pick %s in BagSmith's Settings > General > Language. Empty lines show in English." % english,
            "-- The guide: https://github.com/Shweep8/bagsmith/blob/dev/TRANSLATING.md"] + more + [
            'local _, ns = ...',
            'ns.filesRead = ns.filesRead or {}; ns.filesRead["Locales/%s.lua"] = true' % code,
            'local L = ns.Language and ns.Language("%s", "%s", { english = "%s", draft = true, by = "" })' % (code, name, english),
            END_OF_HEAD]


def write_language(code, head, entries, found):
    counted = forms_of(code)
    out, current = list(head), None
    for key, p in found.items():
        if not wants(code, p):
            continue
        if p.where != current:
            current = p.where
            title = ABOUT.get(os.path.basename(current))
            out += ["", "-- %s" % (title and "%s (%s)" % (title, current) or current)]
        e = entries.get(key)
        value = e.value if e else ""
        if p.one and len(counted) > 2 and not value:
            value = [""] * len(counted)
        if isinstance(value, list):
            out.append("L[%s] = { %s }" % (quote(key), ", ".join(quote(f) for f in value)))
        else:
            out.append("L[%s] = %s" % (quote(key), quote(value)))
    old = [(k, e) for k, e in entries.items() if k not in found and e.done]
    if old:
        out += ["", ASIDE]
        for k, e in old:
            v = "{ %s }" % ", ".join(quote(f) for f in e.value) if isinstance(e.value, list) else quote(e.value)
            out.append("-- L[%s] = %s" % (quote(k), v))
    os.makedirs(FOLDER, exist_ok=True)
    with open(os.path.join(FOLDER, code + ".lua"), "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(out) + "\n")


def list_file(code):
    """A new language's file goes in the TOC, after Core/Locale.lua and the languages before it, and in the load check's
    list (a game that was running when an update came doesn't read new files until it is restarted)."""
    toc = read(TOC)
    entry = "Locales\\%s.lua" % code
    if entry not in toc:
        lines = toc.split("\n")
        at = max(i for i, l in enumerate(lines) if l.startswith("Locales\\") or l == "Core\\Locale.lua")
        lines.insert(at + 1, entry)
        with open(TOC, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(lines))
    init = read(INIT)
    mark = '"Locales/%s.lua"' % code
    if mark not in init:
        new = re.sub(r'(local LC = \{ FILES = \{[^}]*?)( \} \})', lambda m: m.group(1) + ", " + mark + m.group(2), init, count=1)
        if new == init:
            sys.exit("Couldn't find LoadCheck.FILES in Core/Init.lua: add %s to it by hand." % mark)
        with open(INIT, "w", encoding="utf-8", newline="\n") as f:
            f.write(new)


def languages():
    if not os.path.isdir(FOLDER):
        return []
    return sorted(f[:-4] for f in os.listdir(FOLDER) if f.endswith(".lua"))


def main(argv):
    if not argv or argv[0] in ("-h", "--help") or argv[0] not in ("new", "update", "check", "phrases"):
        print(__doc__); return 0 if argv and argv[0] in ("-h", "--help") else 2
    command, codes = argv[0], argv[1:]
    found, trouble = phrases()
    for c in codes:
        if c not in LANGUAGES:
            print("%s isn't one of the game's languages: %s" % (c, ", ".join(sorted(LANGUAGES)))); return 2
    if command == "phrases":
        for key, p in found.items():
            print("%s:%d\t%s" % (p.where, p.line, key.replace("\n", "\\n")))
        print("%d phrases, about %d words" % (len(found), sum(len(k.split()) for k in found)), file=sys.stderr)
        return 0
    if command == "new":
        if len(codes) != 1:
            print("Say which language: %s" % ", ".join(sorted(LANGUAGES))); return 2
        code = codes[0]
        if code in languages():
            print("BagSmith/Locales/%s.lua is there already. To add what's new since: python3 tools/locales.py update %s" % (code, code)); return 2
        write_language(code, head_of(code), {}, found)
        list_file(code)
        print("Made BagSmith/Locales/%s.lua with %d phrases, and added it to the addon. TRANSLATING.md says how to fill it in." % (code, len(found)))
        return 0
    if command == "update":
        if not languages() or any(c not in languages() for c in codes):
            print("Say which of these to update, or none for all: %s" % (", ".join(languages()) or "none yet")); return 2
        failed = 0
        for code in codes or languages():
            head, entries, problems = read_language(code)
            if problems:                    # a line that can't be read would be lost
                print("%s: fix these first, so nothing is lost:" % code)
                for p in problems: print("    " + p)
                failed = 1
                continue
            for key, e in set_aside(code).items():
                if key not in entries or not entries[key].done:
                    entries[key] = e
            write_language(code, head, entries, found)
            list_file(code)
            _, _, left, whole = check(code, found)
            print("%s: %d of %d done, %d to translate, %d set aside at the end" % (code, whole - len(left), whole, len(left), len([1 for k, e in entries.items() if k not in found and e.done])))
        return failed
    # check
    bad = len(trouble)
    for t in trouble: print(t)
    for code in codes or languages():
        if code not in languages():
            print("There is no BagSmith/Locales/%s.lua yet. To start it: python3 tools/locales.py new %s" % (code, code)); return 2
        problems, unused, left, whole = check(code, found)
        if ("Locales\\%s.lua" % code) not in read(TOC):
            problems.append("the file isn't in BagSmith.toc, so the game doesn't read it. Run: python3 tools/locales.py update %s" % code)
        bad += len(problems)
        done = whole - len(left)
        print("%s: %d of %d phrases done (%d%%)%s%s" % (code, done, whole, done * 100 // max(1, whole),
              ", the rest shows in Spanish" if code == "esMX" and left else "", ", %d no longer used" % len(unused) if unused else ""))
        for p in problems: print("    " + p)
        _, entries, _ = read_language(code)
        absent = [p for p in left if p.text not in entries]
        if absent: print("    %d new phrases have no line in the file yet: python3 tools/locales.py update %s" % (len(absent), code))
        if codes:
            for p in left[:40]: print("    to do  %s: %s" % (p.where, short(p.text, 100)))
            if len(left) > 40: print("    and %d more" % (len(left) - 40))
            for line, key in unused[:20]: print('    line %d: BagSmith has no phrase "%s" now' % (line, short(key)))
    if not languages(): print("No languages yet: %d phrases to translate." % len(found))
    if bad: print("%d to fix." % bad)
    return 1 if bad else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
