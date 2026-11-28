#!/usr/bin/env python3
"""Check the live parity roadmap's context budget without editing curated files."""

import argparse
import os
from pathlib import Path
import sys

MAX_LINES = 200
MAX_BYTES = 16_000


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("root", nargs="?", default=".", type=Path)
    parser.add_argument("--plan", default=os.environ.get("PORT_PARITY_PLAN", "plans/parity.md"),
                        help="roadmap path relative to the project root (or absolute)")
    parser.add_argument("--if-present", action="store_true",
                        help="skip repos without a roadmap; do not create one")
    args = parser.parse_args()
    path = args.root / args.plan
    try:
        raw = path.read_bytes()
        text = raw.decode("utf-8")
    except FileNotFoundError:
        if args.if_present:
            return 0
        print(f"Parity roadmap not found: {path}", file=sys.stderr)
        return 1
    except (OSError, UnicodeError) as error:
        print(f"Cannot read parity roadmap {path}: {error}", file=sys.stderr)
        return 1

    lines, size = len(text.splitlines()), len(raw)
    if lines > MAX_LINES or size > MAX_BYTES:
        print(f"Parity roadmap too large: {path}: {lines} lines / {size} bytes; "
              f"limit {MAX_LINES} lines / {MAX_BYTES} bytes.", file=sys.stderr)
        print("Keep the live handoff, next feature, gates and links here. Move detailed "
              "checklists, references and history into linked pages, preserve evidence "
              "and rebase links; read only the pages needed for the current task.", file=sys.stderr)
        return 1
    print(f"Parity roadmap size passed: {path}: {lines} lines / {size} bytes.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
