"""Tests for the sprite pipeline. Run: python -m unittest discover tools/sprites"""

from __future__ import annotations

import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from aseprite import (  # noqa: E402
    LAYER_GROUP,
    AsepriteError,
    Cel,
    Image,
    Layer,
    Sprite,
    Tag,
    read,
    write,
)
from build_sprites import (
    DEFAULT_RECIPE,
    build,
    decode_png,
    encode_png,
    load_recipe,
)  # noqa: E402

RED = (255, 0, 0, 255)
BLUE = (0, 0, 255, 255)


def two_layer_sprite(top_pixel: tuple[int, int, int, int] = BLUE) -> Sprite:
    bottom = Image.blank(2, 1)
    bottom.set(0, 0, RED)
    bottom.set(1, 0, RED)
    top = Image(1, 1, [top_pixel])
    return Sprite(
        width=2,
        height=1,
        layers=[Layer("bottom"), Layer("top")],
        tags=[Tag("idle", 0, 0)],
        durations_ms=[100],
        cels=[{0: Cel(0, 0, bottom), 1: Cel(1, 0, top)}],
    )


class CommittedSheetsTest(unittest.TestCase):
    def test_sheets_match_aseprite_source(self) -> None:
        stale = build(load_recipe(DEFAULT_RECIPE), check=True)
        self.assertEqual(
            stale,
            [],
            "sprite sheets are out of date; run python tools/sprites/build_sprites.py",
        )


class AsepriteFileTest(unittest.TestCase):
    def test_round_trip_keeps_layers_tags_and_pixels(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "test.aseprite"
            write(path, two_layer_sprite())
            sprite = read(path)
        self.assertEqual([layer.name for layer in sprite.layers], ["bottom", "top"])
        self.assertEqual(sprite.tag("idle").to_frame, 0)
        self.assertEqual(sprite.durations_ms, [100])
        self.assertEqual(sprite.composite(0, ["bottom", "top"]).pixels, [RED, BLUE])

    def test_composite_uses_only_listed_layers(self) -> None:
        sprite = two_layer_sprite()
        self.assertEqual(sprite.composite(0, ["bottom"]).pixels, [RED, RED])

    def test_upper_layer_wins_whatever_the_recipe_order(self) -> None:
        sprite = two_layer_sprite()
        self.assertEqual(sprite.composite(0, ["top", "bottom"]).pixels, [RED, BLUE])

    def test_rejects_partially_transparent_pixels(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            path = Path(tmp) / "test.aseprite"
            write(path, two_layer_sprite(top_pixel=(0, 0, 255, 128)))
            with self.assertRaises(AsepriteError):
                read(path)

    def test_unknown_layer_is_an_error(self) -> None:
        with self.assertRaises(AsepriteError):
            two_layer_sprite().composite(0, ["missing"])

    def test_group_expands_to_its_layers(self) -> None:
        sprite = two_layer_sprite()
        sprite.layers = [
            Layer("group", LAYER_GROUP),
            Layer("child", child_level=1),
            Layer("top"),
        ]
        self.assertEqual(sprite.leaf_layers("group"), [1])


class PngTest(unittest.TestCase):
    def test_encode_then_decode_is_lossless(self) -> None:
        image = Image(2, 2, [RED, (0, 0, 0, 0), BLUE, (10, 20, 30, 255)])
        self.assertEqual(decode_png(encode_png(image)), image)


if __name__ == "__main__":
    unittest.main()
