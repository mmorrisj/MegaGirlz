"""Give the exported web build's data file a name of its own for each release.

Browsers keep files they have already fetched, so a data file that is always
called index.pck goes on being the old game after a release. This renames it
to index.<hash of its contents>.pck and points index.html at the new name.
The engine (index.wasm, 40 MB) keeps its name: it only changes with Godot.

Usage: python tools/fingerprint_web.py build/web
"""

from __future__ import annotations

import argparse
import hashlib
import json
import re
from pathlib import Path

CONFIG = re.compile(r"(const GODOT_CONFIG = )(\{.*\})(;)")


def fingerprint(folder: Path) -> Path:
    """Renames the data file in `folder` and returns its new path."""
    page = folder / "index.html"
    pack = folder / "index.pck"
    html = page.read_text(encoding="utf-8")
    match = CONFIG.search(html)
    if match is None:
        raise ValueError(f"{page} has no GODOT_CONFIG line")
    config = json.loads(match[2])
    digest = hashlib.sha256(pack.read_bytes()).hexdigest()[:12]
    renamed = pack.with_name(f"index.{digest}.pck")
    config["mainPack"] = renamed.name
    # The loading bar looks sizes up by file name.
    config["fileSizes"][renamed.name] = config["fileSizes"].pop(pack.name)
    line = match[1] + json.dumps(config, separators=(",", ":")) + match[3]
    page.write_text(html[: match.start()] + line + html[match.end() :], encoding="utf-8")
    pack.rename(renamed)
    return renamed


def main() -> None:
    parser = argparse.ArgumentParser(description="Name the web build's data file after its contents.")
    parser.add_argument("folder", type=Path, help="the exported web build, e.g. build/web")
    print(fingerprint(parser.parse_args().folder))


if __name__ == "__main__":
    main()
