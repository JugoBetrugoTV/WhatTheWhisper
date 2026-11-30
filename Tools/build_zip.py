"""Builds dist/WhatTheWhisper-<version>.zip by hand (folder WhatTheWhisper/ inside), independent of
CI and the packager.

    python Tools/build_zip.py

For a manual upload to Wago.io / a GitHub release, or as a fallback when the release workflow fails.
Leaves out the same files as .pkgmeta (Tools, dist, .github, dot files, CHANGELOG, DESIGN, README),
then checks that every file the TOCs and XML manifests reference is in the zip. Stdlib only.
"""
import os, re, zipfile

ADDON = "WhatTheWhisper"
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
os.chdir(ROOT)
SKIP_DIRS = {".git", ".github", "dist", "Tools", "__pycache__"}
SKIP_FILES = {"CHANGELOG.md", "RELEASE_NOTES.md", "DESIGN.md", "README.md"}

version = re.search(r'ns\.VERSION = "([^"]+)"', open("Core/Namespace.lua", encoding="utf-8").read()).group(1)
os.makedirs("dist", exist_ok=True)
out = os.path.join("dist", "%s-%s.zip" % (ADDON, version))

names = []
for dirpath, dirs, files in os.walk("."):
    dirs[:] = [d for d in dirs if d not in SKIP_DIRS]
    for f in files:
        if f.startswith(".") or f in SKIP_FILES:
            continue
        names.append(os.path.join(dirpath, f)[2:].replace("\\", "/"))

with zipfile.ZipFile(out, "w", zipfile.ZIP_DEFLATED) as z:
    for n in sorted(names):
        z.write(n, ADDON + "/" + n)

inzip = set(zipfile.ZipFile(out).namelist())
missing = []


def norm(base, path):
    return os.path.normpath(os.path.join(os.path.dirname(base), path.replace("\\", "/"))).replace("\\", "/")


def walk_xml(start):
    stack, seen = [start], set()
    while stack:
        x = stack.pop()
        if x in seen or not os.path.exists(x):
            continue
        seen.add(x)
        for m in re.finditer(r'file="([^"]+)"', open(x, encoding="utf-8").read()):
            p = norm(x, m.group(1))
            if ADDON + "/" + p not in inzip:
                missing.append((x, p))
            if p.endswith(".xml"):
                stack.append(p)


for toc in [n for n in names if n.endswith(".toc")]:
    for line in open(toc, encoding="utf-8"):
        line = line.strip()
        if line and not line.startswith("#"):
            p = norm(toc, line)
            if ADDON + "/" + p not in inzip:
                missing.append((toc, p))
            if p.endswith(".xml"):
                walk_xml(p)

print(out, len(names), "files", os.path.getsize(out), "bytes")
print("missing:", sorted(set(missing)) if missing else "none")
