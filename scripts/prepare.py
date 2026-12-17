#!/usr/bin/env python3
"""Apply a minimal, reproducible identity patch to pinned upstream."""
import pathlib, plistlib, subprocess, sys
root = pathlib.Path(sys.argv[1]).resolve()
expected = "a5f157b5f19cb4412adb12df7983282e0d47484c"
actual = subprocess.check_output(["git", "-C", str(root), "rev-parse", "HEAD"], text=True).strip()
if actual != expected:
    raise SystemExit(f"Unexpected upstream commit: {actual}")
path = root / "res" / "Info.plist"
with path.open("rb") as f:
    data = plistlib.load(f)
data["CFBundleDisplayName"] = "Ani h1r0"
data["CFBundleName"] = "Ani h1r0"
# Preserve existing executable, scene configuration and upstream UI.
# Do not request iOS system redesign for the baseline.
data["UIDesignRequiresCompatibility"] = True
with path.open("wb") as f:
    plistlib.dump(data, f, sort_keys=False)
from patch_session import apply
apply(root)
from patch_playback import apply as apply_playback
apply_playback(root)
from patch_feed import apply as apply_feed
apply_feed(root)
print("Pinned upstream:", actual)
