#!/usr/bin/env python3
"""Resize the Fastly emerald badge into the iOS app icon set.

Every file in AppIcon.appiconset is written as 8-bit RGB PNG with no alpha,
using Lanczos downsampling from the 1024×1024 source JPEG.
"""

from __future__ import annotations

import json
import struct
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
SOURCE = ROOT / "tool/icon_fastly_emerald.jpg"
ICONSET = ROOT / "ios/Runner/Assets.xcassets/AppIcon.appiconset"
LAUNCH = ROOT / "ios/Runner/Assets.xcassets/LaunchImage.imageset"
ASSET = ROOT / "assets/icon.png"


def _png_color_type(path: Path) -> int:
    data = path.read_bytes()
    if data[:8] != b"\x89PNG\r\n\x1a\n":
        raise SystemExit(f"{path.name} is not a PNG")
    length, kind = struct.unpack(">I4s", data[8:16])
    if kind != b"IHDR" or length < 13:
        raise SystemExit(f"{path.name} has no IHDR")
    return data[8 + 8 + 8 + 1]  # bit depth then color type


def _save_rgb(image: Image.Image, path: Path, side: int) -> None:
    rgb = image.convert("RGB")
    if rgb.size != (side, side):
        rgb = rgb.resize((side, side), Image.Resampling.LANCZOS).convert("RGB")
    path.parent.mkdir(parents=True, exist_ok=True)
    rgb.save(path, format="PNG")
    saved = Image.open(path)
    if saved.mode != "RGB" or saved.size != (side, side):
        raise SystemExit(f"{path.name}: mode={saved.mode} size={saved.size}, expected RGB {side}x{side}")
    if "transparency" in saved.info or _png_color_type(path) != 2:
        raise SystemExit(f"{path.name} has an alpha channel")
    if b"tRNS" in path.read_bytes():
        raise SystemExit(f"{path.name} contains a tRNS chunk")


def main() -> None:
    master = Image.open(SOURCE).convert("RGB")
    if master.size != (1024, 1024):
        master = master.resize((1024, 1024), Image.Resampling.LANCZOS).convert("RGB")
    contents = json.loads((ICONSET / "Contents.json").read_text())
    written: set[str] = set()
    for item in contents["images"]:
        filename = item["filename"]
        if filename in written:
            continue
        points = float(item["size"].split("x")[0])
        scale = int(item["scale"].replace("x", ""))
        side = int(round(points * scale))
        icon = master if side == 1024 else master.resize((side, side), Image.Resampling.LANCZOS)
        _save_rgb(icon, ICONSET / filename, side)
        written.add(filename)
    for name, side in (("LaunchImage.png", 200), ("LaunchImage@2x.png", 400), ("LaunchImage@3x.png", 600)):
        _save_rgb(master.resize((side, side), Image.Resampling.LANCZOS), LAUNCH / name, side)
    _save_rgb(master.resize((512, 512), Image.Resampling.LANCZOS), ASSET, 512)
    print(f"wrote {len(written)} app icons, 3 launch images, and assets/icon.png as RGB")


if __name__ == "__main__":
    main()
