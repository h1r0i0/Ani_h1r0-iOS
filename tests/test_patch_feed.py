import pathlib
import tempfile
import sys
import unittest
sys.path.insert(0,str(pathlib.Path(__file__).resolve().parents[1]/"scripts"))
from patch_feed import apply, CHANGES

class FeedPatchTests(unittest.TestCase):
    def test_patch_preserves_profile_and_adds_feed(self):
        with tempfile.TemporaryDirectory() as d:
            root=pathlib.Path(d)
            for rel in {c[0] for c in CHANGES}:
                p=root/rel
                p.parent.mkdir(parents=True,exist_ok=True)
                p.write_text("\n".join(old for r,old,new,count in CHANGES if r==rel for _ in range(count)))
            for lang in ("ru","en"):
                p=root/"lang"/(lang+".lproj")/"Localizable.strings"
                p.parent.mkdir(parents=True)
                p.write_text("")
            apply(root)
            nav=(root/"src/Main/MainTabBarController.mm").read_text()
            self.assertIn("H1R0FeedViewController",nav)
            self.assertIn("_profile_nav_controller",nav)
            self.assertTrue((root/"src/Main/H1R0FeedViewController.mm").exists())
            self.assertIn('"h1r0.feed.title" = "Лента"',(root/"lang/ru.lproj/Localizable.strings").read_text())
            with self.assertRaises(ValueError): apply(root)
