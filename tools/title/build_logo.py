"""Draws the game's name for the title screen: MEGA over GIRLZ.

    python tools/title/build_logo.py

Writes assets/ui/logo.png. Heavy letters leaning back like a road to the
horizon, colored in bands, with a dark side below them. The letters are our
own, drawn here as shapes. Don't edit the picture by hand; change this script
and run it again.
"""

import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import encode_png  # noqa: E402

OUT = ROOT / "assets" / "ui" / "logo.png"
WIDTH, HEIGHT = 272, 98

Point = tuple[float, float]
Color = tuple[int, int, int, int]

# The leaning plane: half its width at its far (top) and near (bottom) edge.
TOP, BOTTOM = 2, 92
HALF_TOP, HALF_BOTTOM = 60, 130
LETTER_GAP = 1.3
DEPTH = 5  # how far the dark side shows below the letters

# Each letter is its width, its outline and its holes, on a 10-high box.
LETTERS: dict[str, tuple[float, list[Point], list[list[Point]]]] = {
    "M": (12, [(0, 0), (3.4, 0), (6, 4.6), (8.6, 0), (12, 0), (12, 10), (8.8, 10), (8.8, 5),
               (6.7, 8.6), (5.3, 8.6), (3.2, 5), (3.2, 10), (0, 10)], []),
    "E": (8.4, [(0, 0), (8.4, 0), (8.4, 2.6), (3.2, 2.6), (3.2, 3.9), (7.6, 3.9), (7.6, 6.2),
                (3.2, 6.2), (3.2, 7.4), (8.4, 7.4), (8.4, 10), (0, 10)], []),
    "G": (9.8, [(2, 0), (9.6, 0), (9.6, 2.6), (3.9, 2.6), (3.2, 3.4), (3.2, 6.6), (3.9, 7.4), (6.6, 7.4),
                (6.6, 6.4), (5, 6.4), (5, 4.3), (9.8, 4.3), (9.8, 10), (2, 10), (0, 8), (0, 2)], []),
    "A": (11, [(3.6, 0), (7.4, 0), (11, 10), (7.6, 10), (7, 8.2), (4, 8.2), (3.4, 10), (0, 10)],
          [[(5.5, 3.1), (6.3, 5.9), (4.7, 5.9)]]),
    "I": (3.4, [(0, 0), (3.4, 0), (3.4, 10), (0, 10)], []),
    "R": (10, [(0, 0), (8, 0), (9.6, 1.6), (9.6, 4.8), (8.2, 6.2), (10, 10), (6.6, 10), (5, 6.7),
               (3.2, 6.7), (3.2, 10), (0, 10)],
          [[(3.2, 2.5), (6, 2.5), (6.4, 2.9), (6.4, 4), (6, 4.4), (3.2, 4.4)]]),
    "L": (8, [(0, 0), (3.3, 0), (3.3, 7.4), (8, 7.4), (8, 10), (0, 10)], []),
    "Z": (9.4, [(0, 0), (9.4, 0), (9.4, 2.7), (4.4, 7.4), (9.4, 7.4), (9.4, 10), (0, 10), (0, 7.3),
                (5, 2.6), (0, 2.6)], []),
}

CRIMSON = (196, 18, 74, 255)
PINK = (240, 64, 140, 255)
BLUSH = (255, 160, 204, 255)
DEEP = (15, 74, 82, 255)
TEAL = (63, 157, 176, 255)
ICE = (159, 224, 236, 255)
WHITE = (255, 255, 255, 255)
SIDE = (12, 59, 46, 255)

# Word, its top and bottom row, and its bands: how far down each one reaches.
Bands = list[tuple[float, Color]]
ROWS: list[tuple[str, int, int, Bands]] = [
    ("MEGA", 2, 39, [(0.16, CRIMSON), (0.34, PINK), (0.44, BLUSH), (0.52, DEEP), (0.68, TEAL), (0.82, ICE), (1, WHITE)]),
    ("GIRLZ", 43, 92, [(0.48, WHITE), (0.55, DEEP), (0.68, TEAL), (0.8, ICE), (1, WHITE)]),
]


def inside(polygon: list[Point], x: float, y: float) -> bool:
    hit = False
    for (x0, y0), (x1, y1) in zip(polygon, polygon[1:] + polygon[:1]):
        if (y0 > y) != (y1 > y) and x < x0 + (y - y0) / (y1 - y0) * (x1 - x0):
            hit = not hit
    return hit


def is_ink(word: str, u: float, v: float) -> bool:
    """Whether the word covers (u, v): u runs 0 to 1 across it, v 0 to 10 down."""
    total = sum(LETTERS[letter][0] for letter in word) + LETTER_GAP * (len(word) - 1)
    x = u * total
    for letter in word:
        width, outline, holes = LETTERS[letter]
        if x <= width:
            return inside(outline, x, v) and not any(inside(hole, x, v) for hole in holes)
        x -= width + LETTER_GAP
    return False


def pixels_of(word: str, top: int, bottom: int) -> set[tuple[int, int]]:
    found = set()
    for y in range(top, bottom):
        middle = y + 0.5
        half = HALF_TOP + (middle - TOP) / (BOTTOM - TOP) * (HALF_BOTTOM - HALF_TOP)
        for x in range(WIDTH):
            u = (x + 0.5 - WIDTH / 2) / half / 2 + 0.5
            if 0 <= u <= 1 and is_ink(word, u, (middle - top) / (bottom - top) * 10):
                found.add((x, y))
    return found


def draw() -> Image:
    image = Image.blank(WIDTH, HEIGHT)
    rows = [(pixels_of(word, top, bottom), top, bottom, bands) for word, top, bottom, bands in ROWS]
    for pixels, *_ in rows:
        for step in range(DEPTH, 0, -1):
            for x, y in pixels:
                image.set(x + round(step * 0.75), y + step, SIDE)
    for pixels, top, bottom, bands in rows:
        for x, y in pixels:
            down = (y + 0.5 - top) / (bottom - top)
            image.set(x, y, next(color for reach, color in bands if down <= reach))
    return image


if __name__ == "__main__":
    OUT.parent.mkdir(parents=True, exist_ok=True)
    OUT.write_bytes(encode_png(draw()))
    print(f"wrote: {OUT.relative_to(ROOT)}")
