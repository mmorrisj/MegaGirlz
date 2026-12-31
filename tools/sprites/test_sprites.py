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
    all_recipes,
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
        stale = [p for r in all_recipes() for p in build(load_recipe(r), check=True)]
        self.assertEqual(
            stale,
            [],
            "sprite sheets are out of date; run python tools/sprites/build_sprites.py",
        )


class PoseArtTest(unittest.TestCase):
    """Checks on exported poses that the game relies on."""

    CHARACTERS = DEFAULT_RECIPE.parent
    SLASH_COLORS = {(250, 253, 255), (156, 255, 253)}

    def frames(self, path: Path) -> list[list[tuple[int, int]]]:
        """Opaque pixel positions of each 128x96 frame in a strip."""
        image = decode_png(path.read_bytes())
        return [
            [
                (x - i * 128, y)
                for y in range(image.height)
                for x in range(i * 128, (i + 1) * 128)
                if image.get(x, y)[3]
            ]
            for i in range(image.width // 128)
        ]

    def test_throw_has_no_sword_slash(self) -> None:
        image = decode_png((self.CHARACTERS / "evie/body/star_throw.png").read_bytes())
        slash = [p for p in image.pixels if p[3] and p[:3] in self.SLASH_COLORS]
        self.assertEqual(
            slash, [], "Evie throws shuriken; her throw must not show a slash arc"
        )

    def test_robot_visor_glows_in_every_idle_and_run_frame(self) -> None:
        for animation in ("idle", "run"):
            for frame in self.frames(
                self.CHARACTERS / "sister_base/robot_glow" / f"{animation}.png"
            ):
                self.assertTrue(
                    frame, f"every {animation} frame should have robot glow pixels"
                )

    def test_dash_is_a_low_lunge_with_a_glowing_blade(self) -> None:
        idle = min(y for _, y in self.frames(self.CHARACTERS / "gigi/body/idle.png")[0])
        for frame in self.frames(self.CHARACTERS / "gigi/body/dash.png"):
            ys = [y for _, y in frame]
            self.assertGreaterEqual(max(ys), 94, "the front foot should be planted")
            self.assertGreaterEqual(min(ys), idle + 5, "she should duck into the dash")
        for frame in self.frames(self.CHARACTERS / "sister_base/slash_glow/dash.png"):
            self.assertTrue(frame, "the blade should glow in every dash frame")

    def test_evie_is_whole_in_every_throw_frame(self) -> None:
        """No body part may float free, as when a frame loses part of a leg."""
        for pose in ("star_throw",):
            frames = self.frames(self.CHARACTERS / f"evie/body/{pose}.png")
            self.assertEqual(len(frames), 7, "three releases and four poses of the twirl")
            for index, frame in enumerate(frames):
                self.assertEqual(max(y for _, y in frame), 95, f"{pose} frame {index} should stand on the ground")
                left = set(frame)
                pieces = 0
                while left:
                    pieces += 1
                    stack = [left.pop()]
                    while stack:
                        x, y = stack.pop()
                        near = {(x + dx, y + dy) for dx in (-1, 0, 1) for dy in (-1, 0, 1)} & left
                        left -= near
                        stack.extend(near)
                self.assertEqual(pieces, 1, f"{pose} frame {index} is in {pieces} pieces")

    def test_no_other_sister_has_the_silence_pose(self) -> None:
        self.assertEqual(
            sorted(p.parent.relative_to(self.CHARACTERS).as_posix() for p in self.CHARACTERS.rglob("silence.png")),
            ["gadgets/cannon_arm/glow", "gadgets/cannon_arm/steel", "hush/body", "sister_base/robot_glow", "sister_base/slash_glow"],
        )

    def test_hush_has_every_pose_her_sisters_have(self) -> None:
        poses = {p.name for p in (self.CHARACTERS / "sister_base").glob("*.png")}
        hush = {p.name for p in (self.CHARACTERS / "hush/body").glob("*.png")}
        self.assertEqual(poses - hush, set())

    def test_slide_lies_on_the_ground_and_stays_low(self) -> None:
        for sheet in ("evie/body", "gigi/body", "lucy/body", "hush/body"):
            for frame in self.frames(self.CHARACTERS / sheet / "slide.png"):
                ys = [y for _, y in frame]
                self.assertEqual(max(ys), 95, f"{sheet}: slide should touch the ground")
                self.assertLessEqual(
                    max(ys) - min(ys) + 1, 26, f"{sheet}: slide too tall"
                )


class EnemyArtTest(unittest.TestCase):
    """The small bots' scenes place their sprites by the bottom row."""

    ENEMIES = DEFAULT_RECIPE.parents[1] / "enemies"
    SIZE = 32

    def test_bots_stand_on_the_bottom_row_in_every_frame(self) -> None:
        for bot in ("patrol_bot", "turret_bot", "shield_bot"):
            strips = sorted((self.ENEMIES / bot / "body").glob("*.png"))
            self.assertTrue(strips, f"{bot} should have body sheets")
            for path in strips:
                image = decode_png(path.read_bytes())
                self.assertEqual(image.height, self.SIZE)
                for start in range(0, image.width, self.SIZE):
                    row = [image.get(start + x, self.SIZE - 1) for x in range(self.SIZE)]
                    self.assertTrue(
                        any(p[3] for p in row),
                        f"{bot}/{path.name}: frame {start // self.SIZE} floats",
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


class RecipeTagsTest(unittest.TestCase):
    def build_with(self, tags: str) -> list[str]:
        with tempfile.TemporaryDirectory() as directory:
            base = Path(directory)
            sprite = two_layer_sprite()
            sprite.tags = [Tag("idle", 0, 0), Tag("run", 0, 0)]
            write(base / "source.aseprite", sprite)
            (base / "sprites.toml").write_text(
                'source = "source.aseprite"\n[[sheet]]\nname = "Sheet"\n'
                f'dir = "out"\nlayers = ["bottom"]\n{tags}\n',
                encoding="utf-8",
            )
            written = build(load_recipe(base / "sprites.toml"), check=False)
            return [path.name for path in written]

    def test_every_tag_is_exported_by_default(self) -> None:
        self.assertEqual(self.build_with(""), ["idle.png", "run.png"])

    def test_a_sheet_can_list_its_tags(self) -> None:
        self.assertEqual(self.build_with('tags = ["idle"]'), ["idle.png"])

    def test_a_sheet_can_skip_a_tag(self) -> None:
        self.assertEqual(self.build_with('skip_tags = ["run"]'), ["idle.png"])

    def test_unknown_skipped_tag_is_an_error(self) -> None:
        with self.assertRaises(ValueError):
            self.build_with('skip_tags = ["rnu"]')

    def test_unknown_tag_is_an_error(self) -> None:
        with self.assertRaises(ValueError):
            self.build_with('tags = ["idel"]')


class PngTest(unittest.TestCase):
    def test_encode_then_decode_is_lossless(self) -> None:
        image = Image(2, 2, [RED, (0, 0, 0, 0), BLUE, (10, 20, 30, 255)])
        self.assertEqual(decode_png(encode_png(image)), image)


if __name__ == "__main__":
    unittest.main()
