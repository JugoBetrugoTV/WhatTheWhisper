"""Structure checks that need no game client. Run before every release; CI runs it on every push.

    python Tools/check_structure.py

Checks:
  - every XML manifest parses, every file it names exists
  - every .lua outside Libs/ is loaded by WhatTheWhisper.xml (no forgotten files)
  - every TOC loads files that exist; the Forever (Camelot) TOC stays on a 1.60.x interface
  - locales: every L["..."] the code uses exists in enUS, every locale has every enUS key and no
    stale ones, no duplicates, and the same %s / %d placeholders in the same order as the key
  - the metrics table in DESIGN.md has the numbers Core/Namespace.lua has

Lua syntax is checked separately with luac5.1 in CI. Stdlib only. Exits 1 on any problem.
"""
import glob, os, re, sys
import xml.etree.ElementTree as ET

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
problems = []


def problem(msg):
    problems.append(msg)
    print("::error::" + msg)


def norm(base, path):
    return os.path.normpath(os.path.join(os.path.dirname(base), path.replace("\\", "/"))).replace("\\", "/")


# Manifests -------------------------------------------------------------------
loaded = set()
stack, seen = ["WhatTheWhisper.xml", "Libs/Libs.xml"], set()
while stack:
    x = stack.pop()
    if x in seen:
        continue
    seen.add(x)
    if not os.path.isfile(x):
        problem("missing manifest " + x)
        continue
    try:
        ET.parse(x)
    except ET.ParseError as e:
        problem("XML error in %s: %s" % (x, e))
        continue
    for m in re.finditer(r'file="([^"]+)"', open(x, encoding="utf-8").read()):
        p = norm(x, m.group(1))
        if not os.path.isfile(p):
            problem("%s names missing file %s" % (x, p))
        loaded.add(p)
        if p.endswith(".xml"):
            stack.append(p)

for p in glob.glob("**/*.lua", recursive=True):
    p = p.replace("\\", "/")
    if not p.startswith(("Libs/", "Tools/")) and p not in loaded:
        problem("not loaded by any manifest: " + p)

# TOC files -------------------------------------------------------------------
tocs = sorted(glob.glob("*.toc"))
if not tocs:
    problem("no TOC files")
for toc in tocs:
    for line in open(toc, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#") and not os.path.isfile(norm(toc, line)):
            problem("%s loads missing file %s" % (toc, line))
camelot = "WhatTheWhisper_Camelot.toc"
if os.path.isfile(camelot):
    m = re.search(r"^## Interface:\s*(\d+)", open(camelot, encoding="utf-8").read(), re.M)
    if not m or not 16000 <= int(m.group(1)) < 17000:
        problem("%s: interface should be 1.60.x (16000-16999), is %s" % (camelot, m and m.group(1)))

# Locales ---------------------------------------------------------------------
STR = r'"((?:[^"\\]|\\.)*)"'


def specs(s):
    return [x for x in re.findall(r"%[-+ #0]*\d*(?:\.\d+)?[sdifxXq%]", s) if x != "%%"]


def locale_entries(path):
    text = open(path, encoding="utf-8").read()
    keys = [m.group(1) for m in re.finditer(r"^\s*\[" + STR + r"\]\s*=", text, re.M)]
    values = {m.group(1): m.group(2) for m in
              re.finditer(r"^\s*\[" + STR + r"\]\s*=\s*(?:\n\s*)?" + STR, text, re.M)}
    return keys, values


en_keys, _ = locale_entries("Core/Locale/enUS.lua")
en = set(en_keys)
used = set()
for p in loaded:
    if p.endswith(".lua") and "/Locale/" not in p and os.path.isfile(p):
        used.update(re.findall(r"\bL\[" + STR + r"\]", open(p, encoding="utf-8").read()))
for k in sorted(used - en):
    problem('L["%s"] is used but missing in enUS' % k)

for path in sorted(glob.glob("Core/Locale/*.lua")):
    name = os.path.basename(path)
    if name in ("Locale.lua",):
        continue
    keys, values = locale_entries(path)
    dups = sorted({k for k in keys if keys.count(k) > 1})
    for k in dups:
        problem("%s: duplicate key %s" % (name, k))
    if name == "enUS.lua":
        continue
    have = set(keys)
    missing = [k for k in en_keys if k not in have]
    stale = sorted(have - en)
    if missing:
        problem("%s: %d keys missing, first: %s" % (name, len(missing), missing[0]))
    for k in stale:
        problem("%s: key not in enUS: %s" % (name, k))
    for k, v in values.items():
        if specs(k) != specs(v) and not re.search(r"%\d\$", v):
            problem("%s: placeholders differ for %s" % (name, k))

# Design metrics --------------------------------------------------------------
code = open("Core/Namespace.lua", encoding="utf-8").read()
metrics = 0
design = open("DESIGN.md", encoding="utf-8").read()
table = re.search(r"^### 1\.2 Metrics$(.*?)^#{2,3} ", design, re.M | re.S)
for name, px in re.findall(r"^\| `([A-Z_0-9]+)`\s*\| (\d+)\s*\|", table.group(1) if table else "", re.M):
    metrics += 1
    m = re.search(r"^\s*%s\s*=\s*(\d+)\s*," % name, code, re.M)
    if not m or m.group(1) != px:
        problem("DESIGN.md says %s is %s, Core/Namespace.lua says %s" % (name, px, m and m.group(1)))
if not metrics:
    problem("no metrics table found in DESIGN.md")

print("%d manifest files, %d TOC files, %d enUS keys: %s"
      % (len(loaded), len(tocs), len(en), "ok" if not problems else "%d problems" % len(problems)))
sys.exit(1 if problems else 0)
