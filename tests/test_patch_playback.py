import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "scripts"))
from patch_playback import apply

class PlaybackPatchTests(unittest.TestCase):
    def test_skip_getter_reads_skip_setting(self):
        with tempfile.TemporaryDirectory() as d:
            p = pathlib.Path(d) / "src/Misc/AppDataController.mm"
            p.parent.mkdir(parents=True)
            p.write_text("NSNumber* default_skip_time = [self getSettingsObjectAtKey:app_settings::Playback::preffered_quality];")
            apply(d)
            self.assertIn("Playback::default_skip_time", p.read_text())
            self.assertNotIn("Playback::preffered_quality", p.read_text())
    def test_unexpected_source_is_not_modified(self):
        with tempfile.TemporaryDirectory() as d:
            p = pathlib.Path(d) / "src/Misc/AppDataController.mm"
            p.parent.mkdir(parents=True)
            p.write_text("unexpected")
            with self.assertRaises(ValueError):
                apply(d)
            self.assertEqual("unexpected", p.read_text())
