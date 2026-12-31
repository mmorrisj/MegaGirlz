"""Builds sprite sheets from layered Aseprite sources.

Each source file holds a character's parts on separate layers (the sisters'
shared body and each sister's own parts; the boss and its glow). A recipe (TOML) lists which layers make up each exported sheet. For
every sheet and every animation tag, this writes one horizontal PNG strip,
<sheet dir>/<tag>.png, which the game's SpriteFrames resources point at.

Usage (from the repository root):
    python tools/sprites/build_sprites.py           # export every recipe's sheets
    python tools/sprites/build_sprites.py --check   # fail if any sheet is stale

Every assets/**/sprites.toml is a recipe; pass paths to build only some.

Needs only the Python standard library (3.11+).
"""

from __future__ import annotations

import argparse
import struct
import sys
import tomllib
import zlib
from dataclasses import dataclass, field
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from aseprite import AsepriteError, Image, Sprite, read  # noqa: E402

REPO_ROOT = Path(__file__).resolve().parents[2]
DEFAULT_RECIPE = REPO_ROOT / "assets" / "characters" / "sprites.toml"


def all_recipes() -> list[Path]:
    """Every recipe in the project: each assets/**/sprites.toml."""
    return sorted((REPO_ROOT / "assets").rglob("sprites.toml"))
PNG_SIGNATURE = b"\x89PNG\r\n\x1a\n"


@dataclass
class Sheet:
    name: str
    directory: Path
    layers: list[str]
    tags: list[str] | None = None  # None: every tag in the source
    skip_tags: list[str] = field(default_factory=list)


@dataclass
class Recipe:
    source: Path
    sheets: list[Sheet]


def load_recipe(path: Path) -> Recipe:
    data = tomllib.loads(path.read_text(encoding="utf-8"))
    base = path.parent
    sheets = [
        Sheet(s["name"], base / s["dir"], list(s["layers"]), s.get("tags"), s.get("skip_tags", []))
        for s in data["sheet"]
    ]
    return Recipe(base / data["source"], sheets)


def strip(sprite: Sprite, layers: list[str], from_frame: int, to_frame: int) -> Image:
    """Frames from_frame..to_frame side by side in one image."""
    count = to_frame - from_frame + 1
    out = Image.blank(sprite.width * count, sprite.height)
    for i in range(count):
        frame = sprite.composite(from_frame + i, layers)
        for y in range(sprite.height):
            row = frame.pixels[y * sprite.width : (y + 1) * sprite.width]
            start = y * out.width + i * sprite.width
            out.pixels[start : start + sprite.width] = row
    return out


def encode_png(image: Image) -> bytes:
    def chunk(kind: bytes, payload: bytes) -> bytes:
        return (
            struct.pack(">I", len(payload))
            + kind
            + payload
            + struct.pack(">I", zlib.crc32(kind + payload))
        )

    rows = bytearray()
    for y in range(image.height):
        rows.append(0)  # filter: none
        for pixel in image.pixels[y * image.width : (y + 1) * image.width]:
            rows.extend(pixel)
    header = struct.pack(">IIBBBBB", image.width, image.height, 8, 6, 0, 0, 0)
    return (
        PNG_SIGNATURE
        + chunk(b"IHDR", header)
        + chunk(b"IDAT", zlib.compress(bytes(rows), 9))
        + chunk(b"IEND", b"")
    )


def decode_png(data: bytes) -> Image:
    """Decodes 8-bit RGBA, RGB, or palette PNGs (what editors export)."""
    if not data.startswith(PNG_SIGNATURE):
        raise ValueError("not a PNG file")
    pos = len(PNG_SIGNATURE)
    idat = bytearray()
    palette: list[tuple[int, int, int]] = []
    alphas = b""
    width = height = color_type = 0
    while pos < len(data):
        (length,) = struct.unpack_from(">I", data, pos)
        kind = data[pos + 4 : pos + 8]
        payload = data[pos + 8 : pos + 8 + length]
        pos += 12 + length
        if kind == b"IHDR":
            width, height, depth, color_type, _, _, interlace = struct.unpack(
                ">IIBBBBB", payload
            )
            if depth != 8 or interlace or color_type not in (2, 3, 6):
                raise ValueError("unsupported PNG format (need 8-bit, non-interlaced)")
        elif kind == b"PLTE":
            palette = [tuple(payload[i : i + 3]) for i in range(0, len(payload), 3)]
        elif kind == b"tRNS":
            alphas = payload
        elif kind == b"IDAT":
            idat.extend(payload)
    channels = {2: 3, 3: 1, 6: 4}[color_type]
    stride = width * channels
    raw = zlib.decompress(bytes(idat))
    previous = bytearray(stride)
    pixels: list[tuple[int, int, int, int]] = []
    for y in range(height):
        start = y * (stride + 1)
        kind = raw[start]
        line = bytearray(raw[start + 1 : start + 1 + stride])
        for i in range(stride):
            left = line[i - channels] if i >= channels else 0
            up = previous[i]
            up_left = previous[i - channels] if i >= channels else 0
            if kind == 1:
                line[i] = (line[i] + left) & 0xFF
            elif kind == 2:
                line[i] = (line[i] + up) & 0xFF
            elif kind == 3:
                line[i] = (line[i] + (left + up) // 2) & 0xFF
            elif kind == 4:
                p = left + up - up_left
                pa, pb, pc = abs(p - left), abs(p - up), abs(p - up_left)
                predictor = (
                    left if pa <= pb and pa <= pc else up if pb <= pc else up_left
                )
                line[i] = (line[i] + predictor) & 0xFF
        for x in range(width):
            if color_type == 6:
                pixel = tuple(line[x * 4 : x * 4 + 4])
            elif color_type == 2:
                pixel = (*line[x * 3 : x * 3 + 3], 255)
            else:
                index = line[x]
                pixel = (*palette[index], alphas[index] if index < len(alphas) else 255)
            pixels.append((0, 0, 0, 0) if pixel[3] == 0 else pixel)
        previous = line
    return Image(width, height, pixels)


def build(recipe: Recipe, check: bool) -> list[Path]:
    """Lists the sheets whose pixels differ from the source; unless check is
    True, also rewrites them. Unchanged files are left alone, so a rebuild
    only touches what an edit actually changed."""
    sprite = read(recipe.source)
    stale: list[Path] = []
    known = {tag.name for tag in sprite.tags}
    for sheet in recipe.sheets:
        unknown = (set(sheet.tags or []) | set(sheet.skip_tags)) - known
        if unknown:
            raise ValueError(f"{sheet.name}: no such tag: {', '.join(sorted(unknown))}")
        for tag in sprite.tags:
            if sheet.tags is not None and tag.name not in sheet.tags:
                continue
            if tag.name in sheet.skip_tags:
                continue
            image = strip(sprite, sheet.layers, tag.from_frame, tag.to_frame)
            path = sheet.directory / f"{tag.name}.png"
            if path.exists() and decode_png(path.read_bytes()) == image:
                continue
            stale.append(path)
            if not check:
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_bytes(encode_png(image))
    return stale


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("recipes", nargs="*", type=Path, help="default: all recipes")
    parser.add_argument(
        "--check",
        action="store_true",
        help="only report sheets that differ from the source",
    )
    args = parser.parse_args(argv)
    stale: list[Path] = []
    try:
        for path in args.recipes or all_recipes():
            stale += build(load_recipe(path), args.check)
    except (AsepriteError, KeyError, OSError, ValueError) as error:
        print(f"error: {error}", file=sys.stderr)
        return 2
    if args.check:
        for path in stale:
            print(f"stale: {path.relative_to(REPO_ROOT)}")
        if stale:
            print("Run: python tools/sprites/build_sprites.py", file=sys.stderr)
            return 1
        print("All sprite sheets match their source.")
        return 0
    for path in stale:
        print(f"wrote: {path.relative_to(REPO_ROOT)}")
    print(f"{len(stale)} sheet file(s) updated.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
