"""Writes the CHANGELOG.md section of one version to RELEASE_NOTES.md (used by the release workflow).

    python Tools/release_notes.py 1.0.1        # or v1.0.1
    python Tools/release_notes.py              # version from Core/Namespace.lua

Stdlib only. Exits 1 if the version has no section, so a release without notes does not go out.
"""
import os, re, sys

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))


def current_version():
    src = open(os.path.join(ROOT, "Core", "Namespace.lua"), encoding="utf-8").read()
    return re.search(r'ns\.VERSION = "([^"]+)"', src).group(1)


def section(version):
    text = open(os.path.join(ROOT, "CHANGELOG.md"), encoding="utf-8").read().replace("\r\n", "\n")
    m = re.search(r"^## v%s\b.*?(?=^## v|\Z)" % re.escape(version), text, re.S | re.M)
    return m.group(0).strip() if m else None


def main():
    version = (sys.argv[1] if len(sys.argv) > 1 else current_version()).lstrip("v")
    body = section(version)
    if not body:
        print("no CHANGELOG.md section for v%s" % version)
        return 1
    with open(os.path.join(ROOT, "RELEASE_NOTES.md"), "w", encoding="utf-8", newline="\n") as f:
        f.write(body + "\n")
    print("RELEASE_NOTES.md: v%s, %d lines" % (version, body.count("\n") + 1))
    return 0


if __name__ == "__main__":
    sys.exit(main())
