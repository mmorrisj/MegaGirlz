"""Builds Neon City's tileset and sky from the Warped City pack's pictures.

    python tools/backgrounds/build_neon_city.py

Writes assets/tiles/neon_city/tileset.png: pack_tileset.png (unchanged from
the pack) plus the street tiles the pack lacks, drawn here in its colors, in
the empty top row. Writes assets/backgrounds/neon_city/sky.png: the pack's two
skylines side by side, so the stars repeat less often, with a taller top and
bottom to fill the screen. Don't edit those two by hand; change this script
and run it again.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import decode_png, encode_png  # noqa: E402

TILES = ROOT / "assets" / "tiles" / "neon_city"
SKY = ROOT / "assets" / "backgrounds" / "neon_city"
TILE = 16
EXTRA_SKY = 32  # rows added above the skyline
EXTRA_GROUND = 48  # and below it, so gaps between roofs never show its end

# The pack's own colors.
BLACK = (5, 9, 18, 255)
DARK = (10, 39, 55, 255)
TEAL = (7, 70, 91, 255)
BRIGHT = (13, 123, 137, 255)
EDGE = (37, 237, 207, 255)

# Street tiles by column in the top row: S top, T top with a grate, F and G
# filling, L and R the ends of a raised block.
#   # edge light, + bright, = teal, . dark, space black
STREET_TOP = ["#" * 16, "+" * 16, "=" * 16, "=" * 16, " " * 16]
PLATE = ["." * 15 + " "] * 10 + [" " * 16]
GRATE = ["." * 15 + " ", ". = = = = = =.. "] * 4 + ["." * 15 + " "] * 2 + [" " * 16]
FILL = ["." * 15 + " "] * 3 + ["..=.........=.. "] + ["." * 15 + " "] * 7 + ["..=.........=.. "] + ["." * 15 + " "] * 3 + [" " * 16]
PIPES = ["." * 15 + " "] * 5 + [" " * 16, "=" * 16, "." * 16, " " * 16] + ["." * 15 + " "] * 6 + [" " * 16]
INK = {"#": EDGE, "+": BRIGHT, "=": TEAL, ".": DARK, " ": BLACK}


def with_ends(rows: list[str], left: bool) -> list[str]:
    """The same tile with a bright strip down its outer side."""
    return [("+=" + r[2:] if left else r[:-2] + "=+") if r[0] != "#" else r for r in rows]


STREET = [
    STREET_TOP + PLATE,
    STREET_TOP + GRATE,
    FILL,
    PIPES,
    with_ends(STREET_TOP + PLATE, True),
    with_ends(STREET_TOP + PLATE, False),
    with_ends(FILL, True),
    with_ends(FILL, False),
]


def build_tileset() -> Image:
    tiles = decode_png((TILES / "pack_tileset.png").read_bytes())
    for column, rows in enumerate(STREET):
        assert len(rows) == TILE and all(len(row) == TILE for row in rows), column
        for y, row in enumerate(rows):
            for x, mark in enumerate(row):
                tiles.set(column * TILE + x, y, INK[mark])
    return tiles


def build_sky() -> Image:
    halves = [decode_png((SKY / f"skyline_{half}.png").read_bytes()) for half in "ab"]
    width, height = halves[0].width, halves[0].height
    sky = Image.blank(width * 2, height + EXTRA_SKY + EXTRA_GROUND)
    for y in range(sky.height):
        row = min(max(y - EXTRA_SKY, 0), height - 1)
        for x in range(sky.width):
            sky.set(x, y, halves[x // width].get(x % width, row))
    return sky


def main() -> None:
    for path, image in {TILES / "tileset.png": build_tileset(), SKY / "sky.png": build_sky()}.items():
        path.write_bytes(encode_png(image))
        print(f"{path.name} {image.width}x{image.height}")


if __name__ == "__main__":
    main()
