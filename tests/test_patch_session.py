import pathlib
import sys
import tempfile
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parents[1] / "scripts"))
from patch_session import apply, CHANGES

class PatchTests(unittest.TestCase):
    def fixture(self, root):
        for rel in {c[0] for c in CHANGES}:
            path = root / rel
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text("\n".join(c[1] for c in CHANGES if c[0] == rel), encoding="utf-8")
    def test_patch_and_no_plaintext_write(self):
        with tempfile.TemporaryDirectory() as d:
            root = pathlib.Path(d)
            self.fixture(root)
            apply(root)
            data = (root / "src/Misc/AppDataController.mm").read_text()
            auth = (root / "src/Auth/AuthPerformer.mm").read_text()
            self.assertIn("SecItemCopyMatching", data)
            self.assertIn("SecItemDelete", data)
            self.assertNotIn('setObject:token forKey:@"token"', data)
            self.assertIn('api->set_token("")', auth)
            with self.assertRaises(ValueError):
                apply(root)
    def test_missing_anchor_no_partial_write(self):
        with tempfile.TemporaryDirectory() as d:
            root = pathlib.Path(d)
            self.fixture(root)
            p = root / "src/Auth/AuthPerformer.mm"
            p.write_text("not matching")
            data = root / "src/Misc/AppDataController.mm"
            original = data.read_text()
            with self.assertRaises(ValueError):
                apply(root)
            self.assertEqual(data.read_text(), original)

if __name__ == "__main__":
    unittest.main()
