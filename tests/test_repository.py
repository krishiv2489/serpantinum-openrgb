import json
from pathlib import Path
import re
import struct
import unittest

ROOT = Path(__file__).resolve().parents[1]
MANIFEST = json.loads((ROOT / "serpantinum-plugin.json").read_text())


def heading_ids(text):
    """GitHub-style fragments for the plain Markdown headings in these guides."""
    for title in re.findall(r"^#{1,6} +(.+)$", text, re.MULTILINE):
        yield re.sub(r"[^\w -]", "", title.lower().strip()).replace(" ", "-")


class RepositoryTests(unittest.TestCase):
    def test_program_requirements(self):
        programs = MANIFEST["programs"]
        self.assertIn("python3", programs)
        for name in ("openrgb", "gdbus", "loginctl"):
            self.assertIn({"name": name, "optional": True}, programs)

    def test_manifest_entry_points(self):
        contributions = MANIFEST["contributes"]
        paths = [MANIFEST["main"]]
        paths.extend(module["face"] for module in contributions["barModules"])
        paths.extend(popup["file"] for popup in contributions["popups"])
        for path in paths:
            with self.subTest(entry=path):
                self.assertTrue((ROOT / path).is_file(), path)

    def test_release_metadata(self):
        version = MANIFEST["version"]
        changelog = (ROOT / "CHANGELOG.md").read_text()
        self.assertIn(f"## {version}", changelog.splitlines())
        summary = (ROOT / "docs/RELEASE.md").read_text().splitlines()[0]
        self.assertIn(version, summary.split())

    def test_translation_coverage(self):
        catalog = json.loads((ROOT / "i18n/en.json").read_text())
        manifest = (ROOT / "serpantinum-plugin.json").read_text()
        keys = set(re.findall(r'"@([a-zA-Z]+)"', manifest))
        for path in ROOT.glob("*.qml"):
            keys.update(re.findall(r'\b(?:tr|t)\("([a-zA-Z]+)"', path.read_text()))
        roles = re.search(r'roles: (\[.*?\])', (ROOT / "Main.qml").read_text())
        keys.update(json.loads(roles[1]))
        # Preferences.qml constructs these translation keys dynamically.
        for setting in MANIFEST["contributes"]["settings"]:
            keys.add(setting["key"] + "Hint")
        self.assertFalse(keys - catalog.keys())
        self.assertEqual(catalog["idleMinutes"].count("{minutes}"), 1)

    def test_relative_links(self):
        """Check literal repository paths and heading IDs, skipping external URLs."""
        docs = [
            *ROOT.glob("*.md"),
            *(ROOT / "docs").rglob("*.md"),
            *(ROOT / ".github").rglob("*.md"),
        ]
        for doc in docs:
            body = doc.read_text()
            links = re.findall(r"\]\(([^)]+)\)", body)
            links += re.findall(r'\b(?:href|src|srcset)="([^"]+)"', body)
            for link in links:
                if link.startswith("//") or re.match(r"^[a-zA-Z][a-zA-Z0-9+.-]*:", link):
                    continue
                with self.subTest(document=doc.relative_to(ROOT), link=link):
                    path, _, heading = link.partition("#")
                    path = path.partition("?")[0]
                    target = (doc.parent / path).resolve() if path else doc
                    self.assertTrue(target.is_relative_to(ROOT), link)
                    self.assertTrue(target.exists(), link)
                    if heading and target.suffix == ".md":
                        self.assertIn(heading, set(heading_ids(target.read_text())))

    def test_preview(self):
        preview = ROOT / "preview.png"
        header = preview.read_bytes()[:24]
        self.assertEqual(header[:8], b"\x89PNG\r\n\x1a\n")
        self.assertEqual(struct.unpack(">II", header[16:24]), (1280, 800))
        self.assertLessEqual(preview.stat().st_size, 5 * 1024 * 1024)
