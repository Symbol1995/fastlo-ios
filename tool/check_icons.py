#!/usr/bin/env python3
"""Verify every AppIcon PNG is 8-bit RGB with no alpha.

Uses only the Python standard library so CI does not need Pillow or pip.
"""

from __future__ import annotations

import struct
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
ICONSET = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
PNG_SIG = b"\x89PNG\r\n\x1a\n"


def inspect_png(path: Path) -> tuple[int, int]:
    data = path.read_bytes()
    if data[:8] != PNG_SIG:
        raise SystemExit(f"{path.name} is not a PNG")
    if len(data) < 26:
        raise SystemExit(f"{path.name} is too short to contain IHDR")
    length, kind = struct.unpack(">I4s", data[8:16])
    if kind != b"IHDR" or length < 13:
        raise SystemExit(f"{path.name} has no IHDR")
    bit_depth = data[24]
    color_type = data[25]
    return bit_depth, color_type


def main() -> None:
    pngs = sorted(ICONSET.glob("*.png"))
    if not pngs:
        print(f"::error::No PNG icons found in {ICONSET}")
        raise SystemExit(1)
    bad = 0
    for path in pngs:
        bit_depth, color_type = inspect_png(path)
        print(f"{path.name}: bit={bit_depth} color_type={color_type}")
        if bit_depth != 8 or color_type != 2:
            print(
                f"::error::{path.name} must be 8-bit RGB PNG with no alpha "
                f"(bit depth 8, color type 2); got bit={bit_depth} color_type={color_type}"
            )
            bad = 1
    raise SystemExit(bad)


if __name__ == "__main__":
    main()
