"""Switch pinned upstream device build to its existing simulator library slices."""
import pathlib
import plistlib
import sys

root = pathlib.Path(sys.argv[1]).resolve()
p = root / "CMakeLists.txt"
s = p.read_text()
anchor = "set(CMAKE_OSX_SYSROOT iphoneos)"
if s.count(anchor) != 1 or "/ios-arm64/" not in s:
    raise RuntimeError("Unexpected upstream layout")
s = s.replace(anchor, "set(CMAKE_OSX_SYSROOT iphonesimulator)", 1)
s = s.replace("/ios-arm64/", "/ios-arm64_x86_64-simulator/")
p.write_text(s)
p = root / "res/Info.plist"
with p.open("rb") as f:
    info = plistlib.load(f)
info.pop("CFBundleSupportedPlatforms", None)
with p.open("wb") as f:
    plistlib.dump(info, f, sort_keys=False)
