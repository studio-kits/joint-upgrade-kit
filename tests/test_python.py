"""python -m unittest discover tests"""
import io
import re
import sys
import tempfile
import unittest
from contextlib import redirect_stderr, redirect_stdout
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
sys.path.insert(0, str(ROOT / "cli"))
import joint_check  # noqa: E402

FIXTURE = (ROOT / "tests" / "fixture.luau").read_text(encoding="utf-8")


class JointCheckTests(unittest.TestCase):
    def test_finds_exactly_the_marked_lines(self):
        want = []
        for number, line in enumerate(FIXTURE.split("\n"), 1):
            match = re.search(r"-- expect: ([\w-]+)\s*$", line)
            if match:
                want.append((number, match.group(1)))
        self.assertEqual([f[:2] for f in joint_check.scan(FIXTURE)], want)
        self.assertEqual({rule for _, rule in want}, set(joint_check.ADVICE))

    def test_windows_line_endings(self):
        self.assertEqual(joint_check.scan(FIXTURE.replace("\n", "\r\n")), joint_check.scan(FIXTURE))

    def test_exit_codes(self):
        with tempfile.TemporaryDirectory() as folder, redirect_stdout(io.StringIO()), redirect_stderr(io.StringIO()):
            self.assertEqual(joint_check.main([folder]), 0)
            (Path(folder) / "a.luau").write_text("neck.C0 = x", encoding="utf-8")
            self.assertEqual(joint_check.main([folder]), 1)
            self.assertEqual(joint_check.main([folder + "/missing"]), 2)


if __name__ == "__main__":
    unittest.main()
