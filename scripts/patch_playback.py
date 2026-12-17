"""Fix the skip interval getter reading the preferred video resolution."""
from pathlib import Path

OLD = "NSNumber* default_skip_time = [self getSettingsObjectAtKey:app_settings::Playback::preffered_quality];"
NEW = "NSNumber* default_skip_time = [self getSettingsObjectAtKey:app_settings::Playback::default_skip_time];"

def apply(root):
    path = Path(root) / "src/Misc/AppDataController.mm"
    source = path.read_text(encoding="utf-8")
    if source.count(OLD) != 1:
        raise ValueError("Unexpected skip interval getter")
    path.write_text(source.replace(OLD, NEW, 1), encoding="utf-8")
