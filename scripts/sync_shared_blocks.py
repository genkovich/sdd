#!/usr/bin/env python3
"""Stamp the shared language preamble into every SKILL.md.

The block lives once, between markers, in skills/_shared/language-preamble.md. This script copies
it verbatim to the top of each skills/*/SKILL.md, right under the `# Skill: <name>` heading,
replacing an earlier stamp in place. Edit the source, then run from the repo root:

    python3 scripts/sync_shared_blocks.py            # stamp every skill
    python3 scripts/sync_shared_blocks.py skills/x/SKILL.md ...   # only these files
    python3 scripts/sync_shared_blocks.py --check    # exit 1 if any copy is missing or stale

scripts/validate_plugin.py imports `stamped_block()` / `region_re()` from here, so the stamp
format is defined once.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
SOURCE = ROOT / "skills" / "_shared" / "language-preamble.md"
SOURCE_REL = "_shared/language-preamble.md"
START = "<!-- sdd:language-preamble:start"
END = "<!-- sdd:language-preamble:end -->"
STAMP_START = (f"{START} — generated from {SOURCE_REL}; edit it there, then run "
               f"scripts/sync_shared_blocks.py -->")
H1 = re.compile(r"^# Skill: [^\n]*\n", re.M)


def region_re() -> re.Pattern[str]:
    """A stamped (or source) region: start marker line … end marker line."""
    return re.compile(re.escape(START) + r"[^\n]*-->\n(.*?)\n" + re.escape(END), re.S)


def source_body() -> str:
    m = region_re().search(SOURCE.read_text())
    if not m:
        raise SystemExit(f"{SOURCE.relative_to(ROOT)}: no {START} … {END} region")
    return m.group(1)


def stamped_block() -> str:
    """The exact text every SKILL.md must carry."""
    return f"{STAMP_START}\n{source_body()}\n{END}"


def synced(text: str, block: str) -> str | None:
    """`text` with the block stamped in, or None when there is no `# Skill:` heading."""
    if region_re().search(text):
        return region_re().sub(lambda _: block, text, count=1)
    h1 = H1.search(text)
    if not h1:
        return None
    return text[:h1.end()] + "\n" + block + "\n" + text[h1.end():]


def main(argv: list[str]) -> int:
    check = "--check" in argv
    paths = [Path(a) for a in argv if a != "--check"] or sorted((ROOT / "skills").glob("*/SKILL.md"))
    block = stamped_block()
    stale: list[str] = []
    no_heading: list[str] = []
    for path in paths:
        path = path if path.is_absolute() else (Path.cwd() / path)
        text = path.read_text()
        new = synced(text, block)
        rel = path.resolve().relative_to(ROOT)
        if new is None:
            print(f"  FAIL {rel}: no `# Skill: <name>` heading to stamp under")
            no_heading.append(str(rel))
        elif new != text:
            if check:
                print(f"  STALE {rel}")
                stale.append(str(rel))
            else:
                path.write_text(new)
                print(f"  stamped {rel}")
    if check and stale:
        print(f"{len(stale)} SKILL.md file(s) out of sync — run python3 scripts/sync_shared_blocks.py")
        return 1
    return 1 if no_heading else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
