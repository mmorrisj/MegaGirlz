"""Draws the inside of the final stage's tower.

    python tools/backgrounds/build_heart_tower.py

Writes two tiling layers to assets/backgrounds/heart_tower/: wall.png, dark
panels with tall windows cut out so the night city shows through, and
columns.png, the pillars in front of it with the Heart's crest. Original art,
drawn here. Don't edit the pictures by hand; change this script and run it
again.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import encode_png  # noqa: E402

OUT = ROOT / "assets" / "backgrounds" / "heart_tower"
HEIGHT = 288  # the screen plus room for a camera shake
FLOOR = 214  # where the floor hides the rest

CLEAR = (0, 0, 0, 0)
BLACK = (7, 6, 18, 255)
SEAM = (11, 10, 26, 255)
PANEL = (19, 17, 42, 255)
PANEL_LIGHT = (25, 22, 53, 255)
TRIM = (41, 35, 80, 255)
TRIM_LIGHT = (64, 54, 118, 255)
GLASS = (30, 34, 84, 70)
CONDUIT = (88, 50, 116, 255)
CREST = (58, 38, 88, 255)

HEART = [
    "..##...##..", ".####.####.", "###########", "###########", "###########", "###########",
    ".#########.", "..#######..", "...#####...", "....###....", ".....#.....",
]


def rect(image: Image, x: int, y: int, width: int, height: int, color: tuple[int, int, int, int]) -> None:
    for py in range(max(y, 0), min(y + height, image.height)):
        for px in range(x, x + width):
            image.set(px % image.width, py, color)


def build_wall() -> Image:
    wall = Image.blank(256, HEIGHT)
    rect(wall, 0, 0, 256, HEIGHT, PANEL)
    # Panels, 32x24, staggered like bricks, each lit along its top.
    for row, y in enumerate(range(0, HEIGHT, 24)):
        for x in range(0, 256, 32):
            left = x + 16 * (row % 2)
            rect(wall, left, y, 32, 1, PANEL_LIGHT)
            rect(wall, left, y + 23, 32, 1, SEAM)
            rect(wall, left, y, 1, 24, SEAM)
    # Two conduits that ran from the Heart to the city, and are out now.
    for y in (30, 34):
        rect(wall, 0, y, 256, 2, TRIM)
        for x in range(8, 256, 64):
            rect(wall, x, y, 10, 2, CONDUIT)
    # A tall window with a stepped arch, in thirds.
    for x in (40, 168):
        for inset, top in ((0, 74), (4, 68), (10, 63), (18, 60)):
            rect(wall, x - 3 + inset, top - 3, 54 - 2 * inset, FLOOR - 36 - top + 6, TRIM)
        for inset, top in ((0, 74), (4, 68), (10, 63), (18, 60)):
            rect(wall, x + inset, top, 48 - 2 * inset, FLOOR - 36 - top, GLASS)
        for bar in (15, 31):
            rect(wall, x + bar, 60, 2, FLOOR - 96, TRIM)
        for bar in (98, 138):
            rect(wall, x, bar, 48, 2, TRIM)
        rect(wall, x - 6, FLOOR - 33, 60, 4, TRIM_LIGHT)
    rect(wall, 0, FLOOR - 14, 256, 2, TRIM)
    rect(wall, 0, FLOOR - 12, 256, HEIGHT, SEAM)
    return wall


def build_columns() -> Image:
    columns = Image.blank(320, HEIGHT)
    x, width = 140, 40
    rect(columns, x, 0, width, HEIGHT, PANEL)
    for left, color in ((0, BLACK), (1, TRIM_LIGHT), (2, TRIM), (8, SEAM), (9, PANEL_LIGHT), (30, SEAM), (31, PANEL_LIGHT), (38, SEAM), (39, BLACK)):
        rect(columns, x + left, 0, 1, HEIGHT, color)
    # Capital and base.
    for y, grow in ((20, 6), (26, 3), (FLOOR - 22, 3), (FLOOR - 16, 6)):
        rect(columns, x - grow, y, width + 2 * grow, 6, TRIM)
        rect(columns, x - grow, y, width + 2 * grow, 1, TRIM_LIGHT)
        rect(columns, x - grow, y + 5, width + 2 * grow, 1, BLACK)
    # The Heart's crest on a plate.
    rect(columns, x + 5, 76, 30, 34, SEAM)
    rect(columns, x + 6, 77, 28, 32, BLACK)
    for y, line in enumerate(HEART):
        for i, mark in enumerate(line):
            if mark == "#":
                rect(columns, x + 9 + i * 2, 82 + y * 2, 2, 2, CREST)
    return columns


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for name, image in {"wall": build_wall(), "columns": build_columns()}.items():
        (OUT / f"{name}.png").write_bytes(encode_png(image))
        print(f"{name}.png {image.width}x{image.height}")


if __name__ == "__main__":
    main()
