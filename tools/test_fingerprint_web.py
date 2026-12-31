"""Tests for naming the web build's data file. Run: python -m unittest discover -s tools"""

from __future__ import annotations

import json
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from fingerprint_web import CONFIG, RELOAD, fingerprint  # noqa: E402

PAGE = (
    "<head>\n</head>\n<script>\nconst GODOT_CONFIG = "
    '{"args":[],"executable":"index","fileSizes":{"index.pck":3,"index.wasm":9}};\n'
    "const engine = new Engine(GODOT_CONFIG);\n</script>\n"
)


class FingerprintTest(unittest.TestCase):
    def build(self, pack: bytes, page: str = PAGE) -> Path:
        temporary = tempfile.TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        folder = Path(temporary.name)
        (folder / "index.html").write_text(page, encoding="utf-8")
        (folder / "index.pck").write_bytes(pack)
        return folder

    def test_the_page_loads_the_renamed_file(self) -> None:
        folder = self.build(b"new")
        renamed = fingerprint(folder)
        html = (folder / "index.html").read_text(encoding="utf-8")
        config = json.loads(CONFIG.search(html)[2])
        self.assertEqual(renamed.read_bytes(), b"new")
        self.assertFalse((folder / "index.pck").exists())
        self.assertEqual(config["mainPack"], renamed.name)
        self.assertEqual(config["fileSizes"], {"index.wasm": 9, renamed.name: 3})
        self.assertEqual(config["executable"], "index")
        self.assertIn("new Engine(GODOT_CONFIG);\n</script>", html)

    def test_the_name_changes_only_with_the_game(self) -> None:
        first, same, other = (fingerprint(self.build(pack)).name for pack in (b"one", b"one", b"two"))
        self.assertEqual(first, same)
        self.assertNotEqual(first, other)

    def test_the_page_can_replace_itself(self) -> None:
        folder = self.build(b"new")
        fingerprint(folder)
        html = (folder / "index.html").read_text(encoding="utf-8")
        self.assertEqual(html.count(RELOAD), 1)
        self.assertLess(html.index(RELOAD), html.index("</head>"), "it must be there before the engine loads")

    def test_a_page_without_a_head_stops_the_release(self) -> None:
        folder = self.build(b"new", page=PAGE.replace("</head>", ""))
        with self.assertRaises(ValueError):
            fingerprint(folder)
        self.assertTrue((folder / "index.pck").exists())

    def test_an_unknown_page_stops_the_release(self) -> None:
        folder = self.build(b"new", page="<html></html>")
        with self.assertRaises(ValueError):
            fingerprint(folder)
        self.assertTrue((folder / "index.pck").exists())


if __name__ == "__main__":
    unittest.main()
