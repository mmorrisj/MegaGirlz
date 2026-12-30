"""Tests for the parallel test runner. Run: python -m unittest discover -s tools"""

from __future__ import annotations

import sys
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))

from run_tests import Result, find_problems  # noqa: E402


def finished(part: int, ran: int, listed: int = 5, failed: int = 0) -> Result:
    output = (
        f"ok   test_a.test_b\n\npart {part}/2 of {listed} tests\n"
        f"{ran} tests, {failed} failed (9 checks, {failed} failed)\n"
    )
    return Result(part, 1 if failed else 0, output)


class FindProblemsTest(unittest.TestCase):
    def test_every_test_run_and_passed_is_a_pass(self) -> None:
        self.assertEqual(find_problems([finished(1, 3), finished(2, 2)]), [])

    def test_a_failed_test_fails_the_run(self) -> None:
        self.assertTrue(find_problems([finished(1, 3), finished(2, 2, failed=1)]))

    def test_a_skipped_test_fails_the_run(self) -> None:
        self.assertTrue(find_problems([finished(1, 3), finished(2, 1)]))

    def test_a_part_that_quits_early_fails_the_run(self) -> None:
        early = Result(2, 0, "ok   test_a.test_b\n")
        self.assertTrue(find_problems([finished(1, 3), early]))

    def test_no_tests_at_all_is_not_a_pass(self) -> None:
        empty = [finished(1, 0, listed=0), finished(2, 0, listed=0)]
        self.assertTrue(find_problems(empty))


if __name__ == "__main__":
    unittest.main()
