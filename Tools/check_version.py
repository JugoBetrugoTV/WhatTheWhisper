"""Checks that every TOC and Core/Namespace.lua carry the same version, and optionally that it
matches a git tag. Used by the release workflow; also handy before tagging by hand.

    python Tools/check_version.py            # TOCs and Namespace.lua agree
    python Tools/check_version.py v1.0.1     # ... and equal the tag
    python Tools/check_version.py --wago     # ... and every TOC has a non-empty X-Wago-ID

Stdlib only. Exits 1 on any mismatch.
"""
import glob, os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def toc_field(path, field):
    for line in open(path, encoding="utf-8"):
        m = re.match(r"##\s*%s:\s*(.*?)\s*$" % re.escape(field), line)
        if m:
            return m.group(1)
    return None


def main(args):
    wago = "--wago" in args
    args = [a for a in args if a != "--wago"]
    ok = True
    lua = re.search(r'ns\.VERSION = "([^"]+)"',
                    open(os.path.join(ROOT, "Core", "Namespace.lua"), encoding="utf-8").read()).group(1)
    tocs = sorted(glob.glob(os.path.join(ROOT, "*.toc")))
    for toc in tocs:
        name = os.path.basename(toc)
        version = toc_field(toc, "Version")
        if version != lua:
            print("::error::%s has Version %s, Core/Namespace.lua has %s" % (name, version, lua))
            ok = False
        if wago and not toc_field(toc, "X-Wago-ID"):
            print("::error::%s has no X-Wago-ID, the packager would skip the Wago upload" % name)
            ok = False
    if args:
        tag = args[0]
        if tag != "v" + lua:
            print("::error::tag %s does not match version %s" % (tag, lua))
            ok = False
    print("version %s, %d TOC files: %s" % (lua, len(tocs), "ok" if ok else "FAILED"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
