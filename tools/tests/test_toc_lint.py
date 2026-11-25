import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))
from toc_lint import lint  # noqa: E402

TOC = """## Interface: 16001
## Title: Test
embeds.xml
src\\Core\\A.lua
"""


class TocLintTest(unittest.TestCase):
    def make_addon(self, root: Path, toc: str = TOC) -> Path:
        (root / "src" / "Core").mkdir(parents=True)
        (root / "embeds.xml").write_text("<Ui/>")
        (root / "src" / "Core" / "A.lua").write_text("local _ = 1\n")
        path = root / "Test.toc"
        path.write_text(toc)
        return path

    def test_clean_addon_passes(self):
        with tempfile.TemporaryDirectory() as tmp:
            self.assertEqual(lint(self.make_addon(Path(tmp)), "16001"), [])

    def test_missing_listed_file_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            toc = self.make_addon(Path(tmp), TOC + "src\\Core\\Missing.lua\n")
            errors = lint(toc, "16001")
            self.assertIn("listed file is missing: src\\Core\\Missing.lua", errors)

    def test_unlisted_source_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            toc = self.make_addon(Path(tmp))
            (Path(tmp) / "src" / "Core" / "B.lua").write_text("\n")
            self.assertIn("not listed in TOC: src/Core/B.lua", lint(toc, "16001"))

    def test_interface_mismatch_fails(self):
        with tempfile.TemporaryDirectory() as tmp:
            errors = lint(self.make_addon(Path(tmp)), "16002")
            self.assertEqual(errors, ["## Interface is '16001', expected '16002'"])

    def test_long_file_fails_unless_generated(self):
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            toc = self.make_addon(root, TOC + "src\\Core\\Big.generated.lua\n")
            (root / "src" / "Core" / "A.lua").write_text("x = 1\n" * 201)
            (root / "src" / "Core" / "Big.generated.lua").write_text("x = 1\n" * 500)
            self.assertEqual(lint(toc, "16001"), ["src/Core/A.lua has 201 lines (limit 200)"])


if __name__ == "__main__":
    unittest.main()
