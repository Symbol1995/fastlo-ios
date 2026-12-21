#!/usr/bin/env python3
"""Verify every AppIcon PNG is 8-bit RGB with no alpha, at Contents.json size."""

from __future__ import annotations

import json
import struct
import sys
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
ICONSET = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"


def png_color_type(path: Path) -> tuple[int, int]:
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit(f"{path.name} is not a PNG")
    length, kind = struct.unpack(">I4s", data[8:16])
    if kind != b"IHDR" or length < 13:
        raise SystemExit(f"{path.name} has no IHDR")
    bit_depth = data[24]
    color_type = data[25]
    return bit_depth, color_type


def main() -> None:
    contents = json.loads((ICONSET / "Contents.json").read_text())
    bad = 0
    seen: set[str] = set()
    for item in contents["images"]:
        filename = item["filename"]
        if filename in seen:
            continue
        seen.add(filename)
        path = ICONSET / filename
        if not path.exists():
            print(f"::error::Missing icon {filename}")
            bad = 1
            continue
        points = float(item["size"].split("x")[0])
        scale = int(item["scale"].replace("x", ""))
        side = int(round(points * scale))
        image = Image.open(path)
        bit_depth, color_type = png_color_type(path)
        print(f"{filename}: mode={image.mode} size={image.size} bit={bit_depth} color_type={color_type}")
        if image.mode != "RGB" or image.size != (side, side):
            print(f"::error::{filename} expected RGB {side}x{side}, got {image.mode} {image.size}")
            bad = 1
        if bit_depth != 8 or color_type != 2 or "transparency" in image.info or b"tRNS" in path.read_bytes():
            print(f"::error::{filename} must be 8-bit RGB PNG with no alpha (color type 2)")
            bad = 1
    raise SystemExit(bad)


if __name__ == "__main__":
    main()
