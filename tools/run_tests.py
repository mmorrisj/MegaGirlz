"""Runs the game's tests in parallel, several times faster than one by one.

The tests play the game in real time, so one run mostly waits. This starts
several headless copies of Godot, each running its share of the tests, and
fails if any test fails or any test was not run.

Usage (from the repository root):
    python tools/run_tests.py --godot path/to/godot
    python tools/run_tests.py --godot path/to/godot --pack build/test/MegaGirlz.pck

Needs only the Python standard library (3.11+).
"""

from __future__ import annotations

import argparse
import os
import re
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from dataclasses import dataclass
from pathlib import Path

REPO_ROOT = Path(__file__).resolve().parents[1]
# They mostly wait, so many more than the CPU has cores still helps.
DEFAULT_PARTS = 16
TIMEOUT_SECONDS = 600

LISTED = re.compile(r"^part \d+/\d+ of (\d+) tests$", re.MULTILINE)
SUMMARY = re.compile(r"^(\d+) tests, (\d+) failed", re.MULTILINE)


@dataclass
class Result:
    part: int
    exit_code: int
    output: str

    @property
    def listed(self) -> int | None:
        """How many tests there are in all, or None if the run ended early."""
        match = LISTED.search(self.output)
        return int(match[1]) if match else None

    @property
    def ran(self) -> int:
        match = SUMMARY.search(self.output)
        return int(match[1]) if match else 0

    @property
    def passed(self) -> bool:
        # A run that quits early (e.g. a menu's QUIT) exits 0 without a summary.
        match = SUMMARY.search(self.output)
        return self.exit_code == 0 and match is not None and match[2] == "0"


def run_part(godot: str, pack: Path | None, part: int, parts: int) -> Result:
    with tempfile.TemporaryDirectory(prefix="megagirlz-tests-") as scratch:
        source = ["--main-pack", str(pack)] if pack else ["--path", str(REPO_ROOT)]
        command = [godot, "--headless", *source, "-s", "res://tests/run_tests.gd"]
        command += ["--", f"--part={part}/{parts}"]
        # Its own folder for user:// (saves and settings), so the copies don't
        # overwrite each other's, or the player's.
        env = os.environ | {"XDG_DATA_HOME": scratch, "APPDATA": scratch}
        try:
            done = subprocess.run(
                command,
                # Away from the project, so only the pack is loaded.
                cwd=scratch,
                env=env,
                stdout=subprocess.PIPE,
                stderr=subprocess.STDOUT,
                encoding="utf-8",
                errors="replace",
                timeout=TIMEOUT_SECONDS,
            )
        except subprocess.TimeoutExpired as error:
            output = error.stdout or ""
            if isinstance(output, bytes):  # On Linux it isn't decoded.
                output = output.decode("utf-8", "replace")
            return Result(part, 1, f"{output}\ntimed out after {TIMEOUT_SECONDS} s\n")
        return Result(part, done.returncode, done.stdout)


def find_problems(results: list[Result]) -> list[str]:
    """Why the whole run is not a pass; empty if it is."""
    problems = [f"part {r.part} failed" for r in results if not r.passed]
    totals = {r.listed for r in results}
    ran = sum(r.ran for r in results)
    if len(totals) != 1 or None in totals:
        problems.append("the parts disagree on how many tests there are")
    elif totals != {ran} or ran == 0:
        problems.append(f"{ran} of {totals.pop()} tests ran")
    return problems


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description=__doc__.split("\n\n")[0])
    parser.add_argument("--godot", default="godot", help="the Godot program")
    parser.add_argument("--pack", type=Path, help="test an exported .pck instead")
    parser.add_argument("--parts", type=int, default=DEFAULT_PARTS)
    args = parser.parse_args(argv)
    if args.parts < 2:
        parser.error("--parts must be at least 2")
    pack = args.pack.resolve() if args.pack else None
    started = time.monotonic()
    with ThreadPoolExecutor(args.parts) as pool:
        results = list(
            pool.map(
                lambda part: run_part(args.godot, pack, part, args.parts),
                range(1, args.parts + 1),
            )
        )
    for result in results:
        print(f"--- part {result.part}/{args.parts}\n{result.output.strip()}")
    problems = find_problems(results)
    ran = sum(r.ran for r in results)
    print(f"\n{ran} tests in {time.monotonic() - started:.0f} s, in {args.parts} parts")
    for problem in problems:
        print(f"FAILED: {problem}")
    if not problems:
        print("All tests passed.")
    return 1 if problems else 0


if __name__ == "__main__":
    sys.exit(main())
