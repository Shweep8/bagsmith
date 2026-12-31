#!/usr/bin/env python3
"""tools/locales.py, tried on a copy of the addon: starting a language, what check refuses and what it only reports, and
that update never loses a translator's work. Needs nothing but Python 3: python3 tests/tools/test_locales.py"""
import contextlib, importlib.util, io, os, re, shutil, subprocess, sys, tempfile

HERE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
passed, failed = 0, 0


def check(ok, what):
    global passed, failed
    if ok:
        passed += 1
    else:
        failed += 1
        print("FAIL: " + what)


def main():
    with tempfile.TemporaryDirectory() as work:
        os.makedirs(os.path.join(work, "tools"))
        shutil.copy(os.path.join(HERE, "tools", "locales.py"), os.path.join(work, "tools"))
        shutil.copytree(os.path.join(HERE, "BagSmith"), os.path.join(work, "BagSmith"), ignore=shutil.ignore_patterns("Media", "Locales"))
        toc = os.path.join(work, "BagSmith", "BagSmith.toc")
        with open(toc, encoding="utf-8") as f:                 # as if there were no languages yet
            lines = [l for l in f.read().split("\n") if not l.startswith("Locales\\")]
        with open(toc, "w", encoding="utf-8", newline="\n") as f:
            f.write("\n".join(lines))

        # the tool as a program once, then in here (its phrases read once: BagSmith's own files don't change meanwhile)
        tool = os.path.join(work, "tools", "locales.py")
        r = subprocess.run([sys.executable, tool, "check"], capture_output=True, text=True)
        check(r.returncode == 0 and "No languages yet" in r.stdout, "it runs as a program: " + (r.stdout + r.stderr)[-200:])
        spec = importlib.util.spec_from_file_location("locales_in_test", tool)
        T = importlib.util.module_from_spec(spec); spec.loader.exec_module(T)
        found = T.phrases()
        T.phrases = lambda: found

        def run(*args):
            out = io.StringIO()
            with contextlib.redirect_stdout(out), contextlib.redirect_stderr(out):
                code = T.main(list(args))
            return code, out.getvalue()

        init = os.path.join(work, "BagSmith", "Core", "Init.lua")
        with open(init, encoding="utf-8") as f:
            s = re.sub(r', "Locales/\w+\.lua"', "", f.read())
        with open(init, "w", encoding="utf-8", newline="\n") as f:
            f.write(s)

        def path(code):
            return os.path.join(work, "BagSmith", "Locales", code + ".lua")

        def text(code):
            with open(path(code), encoding="utf-8", newline="") as f:
                return f.read()

        def put(code, s):
            with open(path(code), "w", encoding="utf-8", newline="") as f:
                f.write(s)

        def fill(s, english, value):
            """The file with one phrase's line filled in."""
            start = 'L["%s"] = ' % english
            at = s.index("\n" + start) + 1
            return s[:at] + start + value + s[s.index("\n", at):]

        # starting a language
        code, out = run("check")
        check(code == 0 and "No languages yet" in out, "with no languages, check passes and says so")
        code, out = run("new", "xxXX")
        check(code == 2 and "ruRU" in out and not os.path.exists(path("xxXX")), "a language the game doesn't have is refused, with the ones it has")
        code, out = run("new", "ruRU")
        check(code == 0 and os.path.exists(path("ruRU")), "new makes the file")
        fresh = text("ruRU")
        with open(toc, encoding="utf-8") as f:
            listed = f.read().split("\n")
        check(listed.index("Locales\\ruRU.lua") == listed.index("Core\\Locale.lua") + 1, "and the game reads it, right after Core/Locale.lua")
        with open(os.path.join(work, "BagSmith", "Core", "Init.lua"), encoding="utf-8") as f:
            check('"Locales/ruRU.lua"' in f.read(), "and the load check knows it")
        check("Write your words between the empty quotes" in fresh and "TRANSLATING.md" in fresh and "pick Russian in BagSmith's Settings" in fresh, "its top says how to go on, and where the guide is")
        check('{ "", "", "" }' in fresh and "for 1, 21, 31; for 2, 3, 4, 22; for 5, 11, 20, 0" in fresh, "Russian's counted phrases have three forms, explained at the top")
        code, out = run("new", "ruRU")
        check(code == 2 and text("ruRU") == fresh, "new doesn't write over a file that's there")
        code, out = run("check")
        check(code == 0 and "ruRU: 0 of" in out, "an empty file is not wrong, only not done")
        run("new", "koKR"); run("new", "deDE")
        check('{ "' not in text("koKR").split("return end")[1] and 'L["%d item"]' not in text("koKR"), "Korean's have one form, and no line for a single one")
        check('L["%d item"] = ""' in text("deDE"), "German's have a line for one and a line for the rest")
        with open(toc, encoding="utf-8") as f:
            order = [l for l in f.read().split("\n") if l.startswith("Locales\\")]
        check(order == ["Locales\\ruRU.lua", "Locales\\koKR.lua", "Locales\\deDE.lua"], "each new language goes after the ones before it")

        # what's right
        good = fill(fresh, "Language", '"Язык"')
        good = fill(good, "%d items", '{ "%d предмет", "%d предмета", "%d предметов" }')
        put("ruRU", good)
        code, out = run("check", "ruRU")
        check(code == 0 and "ruRU: 2 of" in out, "two good translations, one of them counted")
        for eol, bom in (("\r\n", ""), ("\n", "\ufeff")):
            put("ruRU", bom + good.replace("\n", eol))
            code, out = run("check", "ruRU")
            check(code == 0 and "ruRU: 2 of" in out, "a file saved by Windows' Notepad reads the same (%r)" % (eol + bom))
        put("ruRU", good.replace('L["Language"] = "Язык"', '  L[ "Language" ]="Язык" ;   -- a note'))
        check(run("check")[0] == 0, "spaces, a semicolon and a note at the end don't matter")

        # what's refused, each with the line it's on
        pair = next(m.group(1) for m in re.finditer(r'\nL\["((?:[^"\\]|\\.)*)"\] = ""', fresh)
                    if re.findall(r"%.", m.group(1)) == ["%s", "%d"])
        color = next(m.group(1) for m in re.finditer(r'\nL\["((?:[^"\\]|\\.)*)"\] = ""', fresh)
                     if m.group(1).count("|cff") == 1 and "%" not in m.group(1))
        def refused(english, value, because, what):
            put("ruRU", fill(good, english, value))
            code, out = run("check")
            number = text("ruRU")[:text("ruRU").index("\nL[\"%s\"]" % english)].count("\n") + 2
            check(code == 1 and because in out and "line %d:" % number in out, "%s: %s" % (what, out.strip()[-260:]))
        refused("Language", '"Язык', "can't be read", "a missing quote")
        refused("Language", '"Say "Язык" here"', "can't be read", "a quote inside that isn't marked")
        refused("Language", '"Язык" .. "x"', "can't be read", "code after the text")
        refused("Language", '"Язык %s"', "has a % and the English doesn't", "a placeholder the English doesn't have")
        refused("Language", '{ "Язык", "Языка", "Языков" }', "takes one translation", "a list where nothing is counted")
        refused("%d items", '{ "%d предмет", "%d предмета" }', "takes 3 forms", "a form missing")
        refused("%d items", '{ "%d предмет", "предмета", "%d предметов" }', "the same placeholders", "a number missing from one form")
        refused(pair, '"раз"', "the same placeholders", "both placeholders missing")
        refused(pair, '"%d раз %s"', "in another order", "placeholders swapped without numbers")
        refused(pair, '"%2$d раз %s"', "Number them all or none", "one numbered, one not")
        refused(pair, '"%1$d раз %2$s"', "has %1$d where", "the wrong kind under a number")
        refused(pair, '"%s раз %d 50%"', "Write a percent sign as %%", "a bare percent sign")
        refused(color, '"без цвета"', "the same color and picture codes", "a color code lost")
        put("ruRU", fill(good, pair, '"%2$d раз %1$s, 50%%"'))
        check(run("check")[0] == 0, "swapped with numbers, and a percent sign written as %%, is right")
        put("ruRU", good + 'L["Language"] = "Ещё раз"\n')
        code, out = run("check")
        check(code == 1 and "is already translated on line" in out, "the same phrase twice")
        put("ruRU", good.replace("if not L then return end", ""))
        check(run("check")[0] == 1, "the start of the file taken out")
        put("ruRU", good.replace('ns.Language("ruRU"', 'ns.Language("deDE"'))
        check(run("check")[0] == 1, "another language's name at the start")

        # keeping up with BagSmith
        old = good.replace('"%d предметов" }', '"%d предметов" }\nL["A phrase from last year"] = "Старая фраза"\nL["Another, never done"] = ""')
        old = "\n".join(l for l in old.split("\n") if not l.startswith('L["Languages'))
        first = next(l for l in fresh.split("\n") if l.startswith("L[") and l.endswith(' = ""') and "%" not in l and '"Language"' not in l)
        old = old.replace(first + "\n", "", 1)                 # as if BagSmith had only now gained it
        put("ruRU", old)
        code, out = run("check")
        check(code == 0 and "2 no longer used" in out, "phrases BagSmith dropped are only reported")
        code, out = run("update", "ruRU")
        now = text("ruRU")
        check(code == 0 and first + "\n" in now, "update adds what's new")
        check('L["Language"] = "Язык"' in now and 'L["%d items"] = { "%d предмет", "%d предмета", "%d предметов" }' in now, "keeps what's translated")
        check('-- L["A phrase from last year"] = "Старая фраза"' in now and "never done" not in now, "sets aside a translation no longer used, at the end, and drops an empty one")
        run("update", "ruRU")
        check(text("ruRU") == now, "and again, the same: what was set aside is still there")
        phrase = first[3:-7]                                   # one that BagSmith drops, and goes back to later
        put("ruRU", fill(now, phrase, '"Как раньше"'))
        every = list(found[0].items())
        del found[0][phrase]
        run("update", "ruRU"); run("update", "ruRU")
        check('-- L["%s"] = "Как раньше"' % phrase in text("ruRU") and '\nL["%s"]' % phrase not in text("ruRU"), "a phrase BagSmith drops: its translation is set aside, and stays there")
        found[0].clear(); found[0].update(every)
        run("update", "ruRU")
        check('\nL["%s"] = "Как раньше"' % phrase in text("ruRU") and '-- L["%s"]' % phrase not in text("ruRU"), "and it's back in use when the phrase is")
        german = text("deDE")
        gap = german.replace(first + "\n", "", 1)
        put("deDE", gap); put("ruRU", old)
        code, out = run("check")
        check(code == 0 and "deDE: 0 of" in out and "1 new phrases have no line in the file yet: python3 tools/locales.py update deDE" in out, "check says which file has no line for a new phrase")
        code, out = run("update")
        check(code == 0 and text("deDE") == german and text("ruRU") == now, "update without a language does them all")
        code, out = run("check")
        check("no line in the file" not in out, "and then no file is behind")
        put("koKR", text("koKR").replace('L["Language"] = ""', 'L["Language"] = "'))
        put("deDE", gap); put("ruRU", now.replace(first + "\n", "", 1))      # one before it, one after
        code, out = run("update")
        check(code == 1 and "koKR: fix these first" in out and text("deDE") == german and text("ruRU") == now, "one it can't read doesn't stop the others")
        put("koKR", text("koKR").replace('L["Language"] = "\n', 'L["Language"] = ""\n'))
        broken = fill(good, "Language", '"Язык')
        put("ruRU", broken)
        code, out = run("update", "ruRU")
        check(code == 1 and text("ruRU") == broken, "update refuses a file with a line it can't read, and leaves it as it is")
        put("ruRU", good.replace('draft = true, by = ""', 'by = "Someone"').replace("-- BagSmith in Russian.", "-- BagSmith in Russian, by hand."))
        run("update", "ruRU")
        check('by = "Someone"' in text("ruRU") and "by hand." in text("ruRU"), "the start of the file, names and all, is the translator's")
        put("ruRU", good)
        with open(toc, encoding="utf-8") as f:
            s = f.read()
        with open(toc, "w", encoding="utf-8", newline="\n") as f:
            f.write(s.replace("Locales\\ruRU.lua\n", ""))
        code, out = run("check")
        check(code == 1 and "isn't in BagSmith.toc" in out, "a file the game would never read")
        check(run("update", "ruRU")[0] == 0 and run("check")[0] == 0, "and update puts it right")
    print("%d passed, %d failed" % (passed, failed))
    return 1 if failed else 0


if __name__ == "__main__":
    sys.exit(main())
