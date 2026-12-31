"""Draws Sunset Harbor's cargo hall in the harbor's own colors.

    python tools/backgrounds/build_cargo_hall.py

Writes assets/props/cargo_hall/*.png. All of it is ours; nothing comes from a
pack. Don't edit the pictures by hand; change this script and run it again.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import encode_png  # noqa: E402

OUT = ROOT / "assets" / "props" / "cargo_hall"

# The Bay Area tiles' colors, and two darker ones for the hall's steel.
BLACK = (0, 0, 0, 255)
NIGHT = (28, 8, 44, 255)
DARK = (56, 16, 88, 255)
PURPLE = (97, 16, 162, 255)
LILAC = (146, 65, 243, 255)
MAROON = (178, 16, 48, 255)
ORANGE = (227, 81, 0, 255)
WHITE = (255, 255, 255, 255)

Color = tuple[int, int, int, int]


def box(image: Image, x: int, y: int, w: int, h: int, color: Color) -> None:
    for yy in range(max(y, 0), min(y + h, image.height)):
        for xx in range(max(x, 0), min(x + w, image.width)):
            image.set(xx, yy, color)


def belt() -> Image:
    """16 px of belt: a tread on top, a dark band for the arrows, an edge."""
    image = Image.blank(16, 16)
    box(image, 0, 0, 16, 16, BLACK)
    box(image, 0, 0, 16, 2, LILAC)
    box(image, 0, 0, 2, 2, WHITE)
    box(image, 0, 2, 16, 1, PURPLE)
    box(image, 0, 3, 16, 10, NIGHT)
    box(image, 0, 13, 16, 2, PURPLE)
    box(image, 6, 13, 4, 2, LILAC)
    return image


def arrow() -> Image:
    """A white chevron pointing right; the belt gives it its color."""
    image = Image.blank(12, 7)
    for y in range(7):
        x = 3 - abs(3 - y)
        for start in (0, 5):
            box(image, start + x, y, 3, 1, WHITE)
    return image


def crate() -> Image:
    image = Image.blank(24, 24)
    box(image, 0, 0, 24, 24, BLACK)
    box(image, 1, 1, 22, 22, MAROON)
    box(image, 1, 1, 22, 2, WHITE)
    box(image, 1, 3, 22, 1, ORANGE)
    box(image, 4, 6, 16, 14, BLACK)
    box(image, 5, 7, 14, 12, ORANGE)
    for i in range(12):
        box(image, 5 + i, 7 + i, 3, 1, MAROON)
    return image


def press() -> Image:
    """Hazard stripes over a dark foot."""
    image = Image.blank(16, 24)
    box(image, 0, 0, 16, 24, PURPLE)
    box(image, 0, 0, 16, 1, LILAC)
    box(image, 0, 8, 16, 16, BLACK)
    for y in range(10, 20):
        for x in range(16):
            image.set(x, y, ORANGE if (x + y) % 16 < 8 else BLACK)
    return image


def steel_top() -> Image:
    image = Image.blank(16, 5)
    box(image, 0, 0, 16, 5, BLACK)
    box(image, 0, 0, 16, 1, WHITE)
    box(image, 0, 1, 16, 2, LILAC)
    return image


def steel_fill() -> Image:
    image = Image.blank(16, 16)
    box(image, 0, 0, 16, 16, DARK)
    box(image, 0, 15, 16, 1, BLACK)
    box(image, 15, 0, 1, 16, BLACK)
    box(image, 2, 7, 2, 2, LILAC)
    box(image, 11, 7, 2, 2, LILAC)
    return image


def flap() -> Image:
    """The rubber strips the crates come out through."""
    image = Image.blank(16, 32)
    box(image, 0, 0, 16, 32, BLACK)
    for x in range(0, 16, 4):
        box(image, x, 0, 3, 32, NIGHT)
        box(image, x, 0, 1, 32, DARK)
    box(image, 0, 0, 16, 3, ORANGE)
    return image


def hall() -> Image:
    """One screen of the open hall: a roof, its girders, posts and a rail."""
    image = Image.blank(480, 256)
    box(image, 0, 0, 480, 20, NIGHT)
    box(image, 0, 20, 480, 2, PURPLE)
    box(image, 0, 34, 480, 3, DARK)
    for x in range(480):
        rise = abs(x % 24 - 12)
        box(image, x, 22 + rise, 1, 2, DARK)
    # Thin and plain, so nobody takes one for a wall.
    for post in range(56, 480, 120):
        box(image, post, 22, 4, 234, DARK)
        box(image, post, 22, 1, 234, PURPLE)
    return image


def main() -> None:
    OUT.mkdir(parents=True, exist_ok=True)
    for draw in (belt, arrow, crate, press, steel_top, steel_fill, flap, hall):
        path = OUT / f"{draw.__name__}.png"
        path.write_bytes(encode_png(draw()))
        print(path.relative_to(ROOT))


if __name__ == "__main__":
    main()
