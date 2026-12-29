#!/usr/bin/env python3
"""Every Russian line that the game can show, file by file. Used by scripts/check.sh to see that none is left without English.

    python3 tools/words.py            what is missing in game/words/en.po, what is there for nothing
    python3 tools/words.py list       all lines, one JSON row each
"""
import glob, json, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
RUSSIAN = re.compile("[А-Яа-яЁё«»№]")


def strings(code):
    """The string literals of a GDScript file, without the comments."""
    at, end = 0, len(code)
    while at < end:
        c = code[at]
        if c == "#":
            at = code.find("\n", at)
            if at < 0:
                return
        elif c in "\"'":
            stop = at + 1
            out = []
            while code[stop] != c:
                if code[stop] == "\\":
                    stop += 1
                    out.append({"n": "\n", "t": "\t"}.get(code[stop], code[stop]))
                else:
                    out.append(code[stop])
                stop += 1
            yield "".join(out)
            at = stop
        at += 1


def everything():
    seen = {}
    for path in sorted(glob.glob(os.path.join(ROOT, "game", "*.gd"))):
        for one in strings(open(path, encoding="utf-8").read()):
            if RUSSIAN.search(one):
                seen.setdefault(one, os.path.basename(path))
    return seen


def catalogue(path):
    """msgid -> msgstr of a .po file."""
    out, key, val, into = {}, None, None, None
    for line in open(path, encoding="utf-8").read().split("\n") + ["msgid \"\""]:
        if line.startswith("msgid "):
            if key:
                out[key] = val
            key, val, into, line = "", "", "key", line[6:]
        elif line.startswith("msgstr "):
            into, line = "val", line[7:]
        if line.startswith('"'):
            text = json.loads(line)
            if into == "key":
                key += text
            else:
                val += text
    return out


def main():
    all_lines = everything()
    if sys.argv[1:] == ["list"]:
        for text, where in all_lines.items():
            print(json.dumps([where, text], ensure_ascii=False))
        return
    english = catalogue(os.path.join(ROOT, "game", "words", "en.po"))
    wrong = 0
    for text, where in all_lines.items():
        said = english.get(text, "")
        marks = lambda s: sorted(re.findall(r"%[ds%]", s))
        if not said:
            print("нет перевода (%s): %s" % (where, text)); wrong += 1
        elif RUSSIAN.search(said):
            print("в переводе остались русские буквы: %s" % said); wrong += 1
        elif marks(said) != marks(text):
            print("не те вставки: %s / %s" % (text, said)); wrong += 1
    for text in english:
        if text not in all_lines:
            print("перевод больше не нужен: %s" % text); wrong += 1
    print("слова: %d строк, ошибок %d" % (len(all_lines), wrong))
    sys.exit(1 if wrong else 0)


main()
