"""Apply independently authored read-only feed and preliminary accent patch."""
from pathlib import Path
import shutil

CHANGES = [
  [
    "src/Main/MainTabBarController.mm",
    "#import \"ProfilesTableViewController.h\"",
    "#import \"ProfilesTableViewController.h\"\n#import \"H1R0FeedViewController.h\"",
    1
  ],
  [
    "src/Main/MainTabBarController.mm",
    "    [self setViewControllers:@[\n        _main_nav_controller,\n        _discover_nav_controller,\n        _bookmarks_nav_controller,\n        _profile_nav_controller\n    ]];",
    "    UINavigationController* feed = [[UINavigationController alloc] initWithRootViewController:[H1R0FeedViewController new]];\n    feed.tabBarItem.title = NSLocalizedString(@\"h1r0.feed.title\", \"\");\n    feed.tabBarItem.image = [UIImage systemImageNamed:@\"text.bubble\"];\n    feed.tabBarItem.selectedImage = [UIImage systemImageNamed:@\"text.bubble.fill\"];\n    [self setViewControllers:@[\n        _main_nav_controller,\n        _discover_nav_controller,\n        _bookmarks_nav_controller,\n        feed,\n        _profile_nav_controller\n    ]];",
    1
  ],
  [
    "src/Misc/AppColor.mm",
    "return [UIColor systemBlueColor];",
    "return [UIColor colorWithRed:244.0/255.0 green:71.0/255.0 blue:75.0/255.0 alpha:1.0];",
    2
  ]
]

STRINGS = {
    "ru": {"title":"Лента", "latest":"Свежее", "loading":"Загрузка…", "retry":"Не удалось загрузить. Повторить", "empty":"Нет записей", "more":"Показать ещё", "confirm":"Открыть запись на официальном сайте?", "cancel":"Отмена", "open_full":"Открыть запись"},
    "en": {"title":"Feed", "latest":"Latest", "loading":"Loading…", "retry":"Couldn't load. Retry", "empty":"No posts", "more":"Load more", "confirm":"Open the post on the official website?", "cancel":"Cancel", "open_full":"Open post"}
}

def apply(root):
    root = Path(root)
    writes = {}
    for rel, before, after, count in CHANGES:
        p = root / rel
        s = writes.get(p) if p in writes else p.read_text(encoding="utf-8")
        if s.count(before) != count:
            raise ValueError(f"Unexpected source anchor: {rel}")
        writes[p] = s.replace(before, after)
    for lang, values in STRINGS.items():
        p = root / "lang" / (lang + ".lproj") / "Localizable.strings"
        s = p.read_text(encoding="utf-8")
        if "h1r0.feed." in s:
            raise ValueError(f"Duplicate strings: {lang}")
        import json
        s += "\n" + "\n".join(f'"h1r0.feed.{k}" = {json.dumps(v,ensure_ascii=False)};' for k,v in values.items()) + "\n"
        writes[p] = s
    overlay = Path(__file__).resolve().parents[1] / "overlay"
    for source in overlay.rglob("*"):
        if source.is_file():
            p = root / source.relative_to(overlay)
            if p.exists():
                raise ValueError(f"Overlay collision: {p}")
            writes[p] = source.read_text(encoding="utf-8")
    for p,s in writes.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(s, encoding="utf-8")
