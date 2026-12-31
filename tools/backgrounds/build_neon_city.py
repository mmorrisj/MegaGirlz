"""Builds Neon City's tileset and sky from the Warped City pack's pictures.

    python tools/backgrounds/build_neon_city.py

Writes assets/tiles/neon_city/tileset.png: pack_tileset.png (unchanged from
the pack) plus the street tiles the pack lacks, drawn here in its colors, in
the empty top row. Writes assets/backgrounds/neon_city/sky.png: the pack's two
skylines side by side, so the stars repeat less often, with a taller top and
bottom to fill the screen. Don't edit those two by hand; change this script
and run it again. The sunrise sky and the sun, for the ending, are made here too.
So are the vehicles of the sky run, assets/props/neon_city/vehicles/: the pack's,
turned to fly right, without their writing, under a flat rack to stand on. The
rack is each picture's top row. The bikes only pass by, so they have no rack.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import decode_png, encode_png  # noqa: E402

TILES = ROOT / "assets" / "tiles" / "neon_city"
SKY = ROOT / "assets" / "backgrounds" / "neon_city"
VEHICLES = ROOT / "assets" / "props" / "neon_city" / "vehicles"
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


# The same sky at sunrise: the pack's few colors, each given a morning one.
SUNRISE = {
    (0, 0, 60): (72, 88, 166), (1, 3, 80): (86, 104, 182), (4, 12, 90): (98, 118, 194),
    (3, 27, 112): (58, 72, 140), (11, 52, 127): (150, 172, 224), (23, 125, 170): (206, 226, 250),
    (33, 0, 75): (132, 126, 196), (84, 0, 82): (186, 140, 196), (136, 12, 79): (232, 154, 180),
    (236, 30, 68): (250, 178, 160), (252, 88, 58): (255, 204, 150), (240, 124, 54): (255, 226, 170),
    (222, 154, 65): (255, 242, 204),
}

CLOUD_TOP = 130  # above this there are only stars and planets
FADED_STAR = (84, 101, 178, 255)


def build_sunrise(sky: Image) -> Image:
    dawn = Image.blank(sky.width, sky.height)
    dawn.pixels = [(*SUNRISE[pixel[:3]], pixel[3]) for pixel in sky.pixels]
    night = (0, 0, 60, 255)
    for y in range(CLOUD_TOP):
        for x in range(sky.width):
            if sky.get(x, y) != night:
                dawn.set(x, y, FADED_STAR)
    return dawn


def build_sun() -> Image:
    """A pale disc in a soft ring, 56 pixels across."""
    sun = Image.blank(56, 56)
    for y in range(56):
        for x in range(56):
            away = ((x - 27.5) ** 2 + (y - 27.5) ** 2) ** 0.5
            if away < 20:
                sun.set(x, y, (255, 250, 226, 255))
            elif away < 23:
                sun.set(x, y, (255, 226, 150, 255))
            elif away < 28:
                sun.set(x, y, (255, 226, 170, 90))
    return sun


# For each vehicle, in the pack picture's own pixels: where the rack goes (left,
# right, top), and the writing to paint over: a box and the spot whose color
# hides it.
RACKS = {"truck": (40, 248, 12), "police": (46, 142, 3), "drone": (6, 54, 17)}
WRITING = {
    "truck": [
        ((178, 54, 195, 64), (174, 60)),  # a number
        ((115, 52, 131, 57), (112, 55)),
        ((107, 80, 137, 88), (106, 78)),
        ((149, 64, 158, 75), (152, 62)),
        ((235, 19, 246, 25), (233, 22)),
    ],
    "police": [((61, 41, 82, 48), (59, 44))],
    "drone": [],
    "bike_red": [((6, 48, 15, 55), (16, 47)), ((35, 16, 48, 29), (33, 22))],
    "bike_yellow": [],
}
BIKES = ("bike_red", "bike_yellow")


def without_writing(name: str) -> Image:
    pack = decode_png((VEHICLES / f"pack_{name}.png").read_bytes())
    for (left, top, right, bottom), spot in WRITING[name]:
        for y in range(top, bottom):
            for x in range(left, right):
                pack.set(x, y, pack.get(*spot))
    return pack


def build_bike(name: str) -> Image:
    pack = without_writing(name)
    out = Image.blank(pack.width, pack.height)
    for y in range(pack.height):
        for x in range(pack.width):
            out.set(pack.width - 1 - x, y, pack.get(x, y))
    return out


def build_vehicle(name: str) -> Image:
    pack = without_writing(name)
    first, last, top = RACKS[name]
    out = Image.blank(pack.width, pack.height - top)
    for y in range(out.height):
        for x in range(pack.width):
            out.set(pack.width - 1 - x, y, pack.get(x, y + top))
    first, last = pack.width - last, pack.width - first
    # Posts from the rack down to the roof, then the rack itself.
    for x in [*range(first + 4, last - 4, 24), last - 5]:
        roof = next((y for y in range(4, out.height) if out.get(x, y)[3]), 0)
        for y in range(4, roof):
            out.set(x, y, TEAL)
            out.set(x + 1, y, DARK)
    for y, color in enumerate((EDGE, BRIGHT, TEAL, BLACK)):
        for x in range(first, last):
            out.set(x, y, color)
    return out


def main() -> None:
    sky = build_sky()
    pictures = {
        TILES / "tileset.png": build_tileset(),
        SKY / "sky.png": sky,
        SKY / "sky_sunrise.png": build_sunrise(sky),
        SKY / "sun.png": build_sun(),
        **{VEHICLES / f"{name}.png": build_vehicle(name) for name in RACKS},
        **{VEHICLES / f"{name}.png": build_bike(name) for name in BIKES},
    }
    for path, image in pictures.items():
        path.write_bytes(encode_png(image))
        print(f"{path.name} {image.width}x{image.height}")


if __name__ == "__main__":
    main()
