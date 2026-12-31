"""Give the exported web build's data file a name of its own for each release.

Browsers keep files they have already fetched, so a data file that is always
called index.pck goes on being the old game after a release. This renames it
to index.<hash of its contents>.pck and points index.html at the new name.
A browser may go on using a saved index.html for a while, which asks for a file
the release took away; the page then fetches itself anew and reloads, once.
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

# Remembers the missing file's name, so a file that is really gone still ends
# in the engine's error message rather than in reloading for ever.
RELOAD = """<script>
/* This saved page asks for an older release: get the new page, once. */
(() => {
	const load = window.fetch;
	const isFirstTime = (name) => {
		try {
			if (sessionStorage.getItem('missing') === name) return false;
			sessionStorage.setItem('missing', name);
			return true;
		} catch (error) {
			return false;
		}
	};
	window.fetch = async (...request) => {
		const response = await load(...request);
		const name = String(request[0]);
		if (response.status !== 404 || !name.endsWith('.pck') || !isFirstTime(name)) return response;
		await load(location.href, { cache: 'reload' });
		location.reload();
		return new Promise(() => {});
	};
})();
</script>
"""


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
    html = html[: match.start()] + line + html[match.end() :]
    if "</head>" not in html:
        raise ValueError(f"{page} has no </head> to put the reload script before")
    page.write_text(html.replace("</head>", RELOAD + "</head>", 1), encoding="utf-8")
    pack.rename(renamed)
    return renamed


def main() -> None:
    parser = argparse.ArgumentParser(description="Name the web build's data file after its contents.")
    parser.add_argument("folder", type=Path, help="the exported web build, e.g. build/web")
    print(fingerprint(parser.parse_args().folder))


if __name__ == "__main__":
    main()
