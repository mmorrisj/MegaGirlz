"""Makes the Old Works' tiles, wall and sky from two packs' pictures.

    python tools/backgrounds/build_old_works.py

Reads the pack_*.png files in assets/backgrounds/old_works/ and writes sky.png
and wall.png there, and assets/tiles/old_works/tileset.png. Don't edit those by
hand; change this script and run it again.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import decode_png, encode_png  # noqa: E402

SCENERY = ROOT / "assets" / "backgrounds" / "old_works"
TILES = ROOT / "assets" / "tiles" / "old_works"

TILE = 16
FLOOR = 176  # where the floor begins in the pack's wall picture
EXTRA_WALL = 48  # more wall above the picture, up to past the screen's top
PIPES = 24  # how far down the pipes hang
EXTRA_SKY = 64

# The pack's own colors, and a lighter edge that says "stand here".
BLACK = (16, 24, 24, 255)
DARK = (24, 32, 32, 255)
STEEL = (40, 48, 48, 255)
LIGHT = (56, 72, 72, 255)
EDGE = (122, 160, 152, 255)


def paste(out: Image, picture: Image, left: int, top: int) -> None:
    for y in range(picture.height):
        for x in range(picture.width):
            pixel = picture.get(x, y)
            if pixel[3] and 0 <= y + top < out.height:
                out.set(x + left, y + top, pixel)


def read(name: str) -> Image:
    return decode_png((SCENERY / f"pack_{name}.png").read_bytes())


def build_wall() -> Image:
    wall = read("wall")
    out = Image.blank(wall.width, EXTRA_WALL + FLOOR)
    for y in range(out.height):
        for x in range(out.width):
            out.set(x, y, wall.get(x, max(y - EXTRA_WALL, 0)))
    paste(out, read("columns"), 0, EXTRA_WALL)
    for y in range(EXTRA_WALL):  # the columns go on up
        for x in range(out.width):
            out.set(x, y, out.get(x, EXTRA_WALL))
    paste(out, read("pipes"), 0, PIPES)
    return out


def build_sky() -> Image:
    pack = read("sky")
    out = Image.blank(pack.width, pack.height + EXTRA_SKY)
    for y in range(out.height):
        for x in range(out.width):
            out.set(x, y, pack.get(x, max(y - EXTRA_SKY, 0)))
    return out


def plate(out: Image, column: int, row: int, lit: bool) -> None:
    """A riveted steel plate; `lit` along its top for the top of a wall."""
    for y in range(TILE):
        for x in range(TILE):
            color = STEEL
            if x == TILE - 1 or y == TILE - 1:
                color = BLACK
            elif x == 0 or y == 0:
                color = LIGHT
            elif (x, y) in ((3, 3), (11, 3), (3, 11), (11, 11)):
                color = BLACK
            if lit and y < 2:
                color = EDGE if y == 0 else LIGHT
            out.set(column * TILE + x, row * TILE + y, color)


def build_tileset() -> Image:
    """Rows 0 to 2 are the floor, four tiles wide. Row 3: a plate, a plate with
    a lit top, and the dark inside of things."""
    wall = read("wall")
    out = Image.blank(4 * TILE, 4 * TILE)
    for y in range(3 * TILE):
        for x in range(4 * TILE):
            out.set(x, y, EDGE if y == 0 else wall.get(x, FLOOR + y))
    plate(out, 0, 3, False)
    plate(out, 1, 3, True)
    for y in range(TILE):
        for x in range(TILE):
            out.set(2 * TILE + x, 3 * TILE + y, BLACK)
            out.set(3 * TILE + x, 3 * TILE + y, DARK)
    return out


def main() -> None:
    pictures = {
        SCENERY / "wall.png": build_wall(),
        SCENERY / "sky.png": build_sky(),
        TILES / "tileset.png": build_tileset(),
    }
    for path, image in pictures.items():
        path.write_bytes(encode_png(image))
        print(f"{path.name} {image.width}x{image.height}")


if __name__ == "__main__":
    main()
