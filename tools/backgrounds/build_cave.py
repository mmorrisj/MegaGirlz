"""Builds the cave tiles for Magic Cliffs from the pack's own rock pictures.

    python tools/backgrounds/build_cave.py

The pack has cave walls and a cave window, but no cave floor or ceiling.
Writes assets/tiles/magic_cliffs/cave.png: single 16 px tiles, so a cave can
be painted freely. The floor is the pack's stone path on cave rock, and the
ceiling is its cave wall turned a quarter. Don't edit the picture by hand;
change this script and run it again.

Columns 0-6 are solid rock, and the block from column 8 on is the wall behind:
hazier, and not solid.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import decode_png, encode_png  # noqa: E402

TILES = ROOT / "assets" / "tiles" / "magic_cliffs"
TILE = 16
COLUMNS, ROWS = 17, 8
# The wall behind is mixed with this, as if seen through damp air.
HAZE = (72, 112, 122)
HAZE_AMOUNT = 0.42


def crop(image: Image, x: int, y: int, width: int, height: int) -> Image:
    part = Image.blank(width, height)
    for row in range(height):
        for column in range(width):
            part.set(column, row, image.get(x + column, y + row))
    return part


def paste(target: Image, part: Image, column: int, row: int) -> None:
    for y in range(part.height):
        for x in range(part.width):
            target.set(column * TILE + x, row * TILE + y, part.get(x, y))


def turned(part: Image) -> Image:
    """A quarter turn clockwise: what was on the right is at the bottom."""
    result = Image.blank(part.height, part.width)
    for y in range(part.height):
        for x in range(part.width):
            result.set(part.height - 1 - y, x, part.get(x, y))
    return result


def on_rock(part: Image, old: tuple, rock: tuple) -> Image:
    """The part with one color swapped and its holes filled with rock."""
    result = Image.blank(part.width, part.height)
    result.pixels = [rock if p[3] == 0 or p == old else p for p in part.pixels]
    return result


def corner(floor: Image, face: Image, left: bool) -> Image:
    """The floor's end above a cliff face: the face's outline and lit rim."""
    result = Image.blank(TILE, TILE)
    for y in range(TILE):
        for x in range(TILE):
            from_edge = x if left else TILE - 1 - x
            use_face = face.get(x, y)[3] == 0 or (from_edge < 7 and y > 4)
            result.set(x, y, face.get(x, y) if use_face else floor.get(x, y))
    return result


def hazy(part: Image) -> Image:
    result = Image.blank(part.width, part.height)
    result.pixels = [
        (*(round(c + (h - c) * HAZE_AMOUNT) for c, h in zip(p[:3], HAZE)), p[3]) if p[3] else p
        for p in part.pixels
    ]
    return result


def build(pack: Image) -> Image:
    def cells(column: int, row: int, width: int, height: int) -> Image:
        return crop(pack, column * TILE, row * TILE, width * TILE, height * TILE)

    rock = pack.get(50 * TILE + 8, 9 * TILE + 8)
    ground = pack.get(25 * TILE + 8, 7 * TILE)
    fill = Image.blank(TILE, TILE)
    fill.pixels = [rock] * (TILE * TILE)
    speckled = on_rock(cells(43, 3, 3, 3), ground, rock)
    left_face, right_face = cells(48, 6, 2, 2), cells(51, 6, 2, 2)
    # Two pixels of stone stand above the line she walks on.
    floor = on_rock(crop(pack, 24 * TILE, 12 * TILE - 3, 2 * TILE, TILE), ground, rock)

    sheet = Image.blank(COLUMNS * TILE, ROWS * TILE)
    paste(sheet, fill, 0, 0)
    paste(sheet, floor, 1, 0)
    paste(sheet, corner(crop(floor, 0, 0, TILE, TILE), crop(left_face, 0, 0, TILE, TILE), True), 3, 0)
    paste(sheet, corner(crop(floor, TILE, 0, TILE, TILE), crop(right_face, TILE, 0, TILE, TILE), False), 4, 0)
    paste(sheet, on_rock(speckled, ground, rock), 0, 1)
    paste(sheet, left_face, 3, 1)
    paste(sheet, right_face, 5, 1)
    paste(sheet, turned(right_face), 3, 3)
    paste(sheet, cells(47, 3, 2, 2), 0, 4)
    paste(sheet, cells(52, 3, 2, 2), 5, 3)
    paste(sheet, hazy(fill), 8, 0)
    paste(sheet, hazy(speckled), 8, 1)
    paste(sheet, hazy(left_face), 8, 4)
    paste(sheet, hazy(right_face), 8, 6)
    paste(sheet, hazy(cells(47, 12, 6, 7)), 11, 0)
    return sheet


def main() -> None:
    sheet = build(decode_png((TILES / "tileset.png").read_bytes()))
    (TILES / "cave.png").write_bytes(encode_png(sheet))
    print(f"cave.png {sheet.width}x{sheet.height}")


if __name__ == "__main__":
    main()
