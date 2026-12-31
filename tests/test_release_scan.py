"""The release scan stops personal data, and lets the licence publish its contact."""
import sys
import tempfile
import unittest
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parents[1] / "tools"))
import make_release  # noqa: E402

# Built here rather than written out, so this file is not itself a finding.
ADDRESS = "licensor" + "@" + "example.org"
HOME = "/" + "home/somebody"


class ReleaseScan(unittest.TestCase):
    def _scan(self, name, text):
        with tempfile.TemporaryDirectory() as d:
            root = Path(d)
            (root / name).parent.mkdir(parents=True, exist_ok=True)
            (root / name).write_text(text, encoding="utf-8")
            old = make_release.ROOT
            make_release.ROOT = root
            try:
                return make_release.scan([root / name])
            finally:
                make_release.ROOT = old

    def test_the_licence_may_publish_a_contact_address(self):
        self.assertEqual(self._scan("LICENSE", f"Contact: {ADDRESS}\n"), [])

    def test_an_address_anywhere_else_is_still_a_finding(self):
        found = self._scan("docs/notes.md", f"mail {ADDRESS}\n")
        self.assertEqual(len(found), 1)
        self.assertIn("e-mail address", found[0])

    def test_the_licence_is_still_checked_for_everything_else(self):
        found = self._scan("LICENSE", f"built in {HOME}/eli-vr\n")
        self.assertEqual(len(found), 1)
        self.assertIn("home directory path", found[0])


class TheMacDownload(unittest.TestCase):
    def test_the_licence_check_is_inside_the_app_and_both_kinds_of_mac_open_it_before_it_is_published(self):
        """Beside the app the check was lost: macOS runs a downloaded app from a copy of the app alone."""
        root = Path(__file__).resolve().parents[1]
        flow = (root / ".github/workflows/release.yml").read_text(encoding="utf-8")
        self.assertIn("packaging/macos/build_app.sh in/export-macos/ELI-VR.zip in/bridge-macos/eli-vr-desktop-bridge", flow)
        self.assertIn("runner: [macos-15-intel, macos-15]", flow)
        self.assertIn("needs: [check, package, open-macos]", flow)
        self.assertIn("Contents/MacOS/$(basename", (root / "packaging/macos/build_app.sh").read_text(encoding="utf-8"))
        self.assertRegex((root / "export_presets.cfg").read_text(encoding="utf-8"), r'privacy/microphone_usage_description="\w')
        self.assertIn("NSMicrophoneUsageDescription", (root / "packaging/macos/build_app.sh").read_text(encoding="utf-8"))
        self.assertIn("dir.path_join(name.get_file())", (root / "scripts/core/licence.gd").read_text(encoding="utf-8"))


if __name__ == "__main__":
    unittest.main()
