"""Splits the Bay Area background into layers that can scroll separately.

    python tools/backgrounds/split_bay_area.py

Reads assets/backgrounds/bay_area/background.png (unchanged from the pack) and
writes sky.png, clouds.png and water.png next to it. Don't edit those by hand;
change this script and run it again.

Every row of the sky is a single color, so a cloud pixel is simply one that
differs from its row's sky color. The sky also gets a taller, darker top: the
sprites are easier to see against it, and the pack's picture is shorter than
the screen.
"""

import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools" / "sprites"))
from aseprite import Image  # noqa: E402
from build_sprites import decode_png, encode_png  # noqa: E402

FOLDER = ROOT / "assets" / "backgrounds" / "bay_area"
HORIZON = 165  # first row of water
EXTRA_SKY = 48  # rows added above the picture
CLOUD_SHADE = (0xE3, 0x51, 0x00, 255)  # only clouds use it
CLEAR = (0, 0, 0, 0)
# The added dusk, from the top down: color and height in rows.
DUSK = [
    ((0x4A, 0x1C, 0x4E, 255), 30),
    ((0x72, 0x26, 0x56, 255), 26),
    ((0x9A, 0x30, 0x5C, 255), 24),
    ((0xBC, 0x39, 0x60, 255), 22),
]


def split(picture: Image) -> dict[str, Image]:
    width = picture.width
    sky_rows = []
    clouds = Image.blank(width, HORIZON)
    for y in range(HORIZON):
        row = [picture.get(x, y) for x in range(width)]
        not_cloud = Counter(p for p in row if p != CLOUD_SHADE)
        # A row that is cloud from edge to edge takes the sky of the row above.
        sky = not_cloud.most_common(1)[0][0] if not_cloud else sky_rows[-1]
        sky_rows.append(sky)
        for x, pixel in enumerate(row):
            clouds.set(x, y, CLEAR if pixel == sky else pixel)

    sky_rows = [sky_rows[0]] * EXTRA_SKY + sky_rows
    sky_image = Image.blank(width, len(sky_rows))
    dusk = [color for color, height in DUSK for _ in range(height)]
    for y, base in enumerate(sky_rows):
        color = dusk[y] if y < len(dusk) else base
        below = dusk[y + 2] if y + 2 < len(dusk) else sky_rows[len(dusk)]
        if y >= len(dusk):
            below = base
        for x in range(width):
            # The last two rows of each band are a checkerboard with the next.
            sky_image.set(x, y, below if (x + y) % 2 else color)

    water = Image.blank(width, picture.height - HORIZON)
    for y in range(water.height):
        for x in range(width):
            water.set(x, y, picture.get(x, HORIZON + y))
    return {"sky": sky_image, "clouds": clouds, "water": water}


def main() -> None:
    picture = decode_png((FOLDER / "background.png").read_bytes())
    for name, image in split(picture).items():
        (FOLDER / f"{name}.png").write_bytes(encode_png(image))
        print(f"{name}.png {image.width}x{image.height}")


if __name__ == "__main__":
    main()
