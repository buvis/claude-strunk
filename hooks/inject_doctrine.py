#!/usr/bin/env python3
"""SessionStart hook: print strunk's build-minimalism doctrine to stdout.

Fails open on any error - never blocks session start.
"""

import os
import pathlib
import sys


def main() -> int:
    if os.environ.get("STRUNK_NO_DOCTRINE") == "1":
        return 0
    try:
        doctrine_path = pathlib.Path(__file__).parent / "doctrine.txt"
        sys.stdout.write(doctrine_path.read_text(encoding="utf-8"))
    except Exception:
        pass
    return 0


if __name__ == "__main__":
    sys.exit(main())
