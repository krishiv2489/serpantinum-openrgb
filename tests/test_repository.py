import json
from pathlib import Path
import re
import unittest

ROOT = Path(__file__).resolve().parents[1]


class RepositoryTests(unittest.TestCase):
    def test_translation_coverage(self):
        catalog = json.loads((ROOT / "i18n/en.json").read_text())
        manifest = (ROOT / "serpantinum-plugin.json").read_text()
        keys = set(re.findall(r'"@([a-zA-Z]+)"', manifest))
        for path in ROOT.glob("*.qml"):
            keys.update(re.findall(r'\b(?:tr|t)\("([a-zA-Z]+)"', path.read_text()))
        roles = re.search(r'roles: (\[.*?\])', (ROOT / "Main.qml").read_text())
        keys.update(json.loads(roles[1]))
        self.assertFalse(keys - catalog.keys())

    def test_relative_links(self):
        for doc in ROOT.rglob("*.md"):
            for link in re.findall(r'\]\(([^)]+)\)', doc.read_text()):
                if "://" not in link and not link.startswith("#"):
                    self.assertTrue((doc.parent / link.split("#")[0]).exists(), link)

    def test_preview(self):
        preview = ROOT / "preview.png"
        self.assertEqual(preview.read_bytes()[:8], b"\x89PNG\r\n\x1a\n")
        self.assertLessEqual(preview.stat().st_size, 5 * 1024 * 1024)
