#!/usr/bin/env python3
"""Sync or verify that bootstrap-vps.sh embeds ssh-key-menu.sh verbatim."""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
BOOTSTRAP_PATH = ROOT / "bootstrap-vps.sh"
MENU_PATH = ROOT / "ssh-key-menu.sh"
START_MARKER = "cat > \"${TARGET_PATH}\" <<'MENU'\n"
END_MARKER = "\nMENU\n"


def normalize_lf(text: str) -> str:
    return text.replace("\r\n", "\n").replace("\r", "\n")


def extract_bounds(bootstrap_text: str) -> tuple[int, int]:
    start_idx = bootstrap_text.find(START_MARKER)
    if start_idx < 0:
        raise RuntimeError(f"Start marker not found in {BOOTSTRAP_PATH}")
    body_start = start_idx + len(START_MARKER)
    end_idx = bootstrap_text.find(END_MARKER, body_start)
    if end_idx < 0:
        raise RuntimeError(f"End marker not found in {BOOTSTRAP_PATH}")
    return body_start, end_idx + 1


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument(
        "--check",
        action="store_true",
        help="Verify bootstrap-vps.sh matches ssh-key-menu.sh without modifying files.",
    )
    args = parser.parse_args()

    bootstrap_text = normalize_lf(BOOTSTRAP_PATH.read_text(encoding="utf-8"))
    menu_text = normalize_lf(MENU_PATH.read_text(encoding="utf-8"))
    if not menu_text.endswith("\n"):
        menu_text += "\n"

    body_start, body_end = extract_bounds(bootstrap_text)
    embedded = bootstrap_text[body_start:body_end]

    if args.check:
        if embedded != menu_text:
            print(
                "ERROR: bootstrap-vps.sh embedded MENU script is out of sync with ssh-key-menu.sh.\n"
                "Run: python scripts/sync_bootstrap.py",
                file=sys.stderr,
            )
            return 1
        print("OK: bootstrap-vps.sh is in sync with ssh-key-menu.sh.")
        return 0

    updated = bootstrap_text[:body_start] + menu_text + bootstrap_text[body_end:]
    with BOOTSTRAP_PATH.open("w", encoding="utf-8", newline="\n") as fh:
        fh.write(updated)
    with MENU_PATH.open("w", encoding="utf-8", newline="\n") as fh:
        fh.write(menu_text)
    print(f"Synced {BOOTSTRAP_PATH.name} from {MENU_PATH.name} ({len(menu_text.splitlines())} lines).")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
