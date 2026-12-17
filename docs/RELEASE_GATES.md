# Release 1.0 acceptance (Android parity)
Source: official https://anixart-app.com/faq and https://anixart-app.com/beta/; checked 2026-12-17. Current public documentation describes the four-section floating navigation: Главная / Обзор / Закладки / Лента, separate contextual search, and profile access from the header avatar. The pinned iOS upstream instead uses a profile tab and embedded search. No claim of visual parity.

| Gate | Evidence / state |
| --- | --- |
| ARM64 build | Xcode BUILD SUCCEEDED on run 50068701780, attempt 2; package command failed because lipo operand order was wrong. Fixed on main at 1d992a1651c9c698c441240a7aa98ecbb1bfe90c; new run 50155439158 must finish. |
| Account token | Upstream uses NSUserDefaults and does not clear the in-memory API token on logout. This branch applies Keychain migration and clears API token; runtime test required. |
| Original APK/screenshots | NOT RUN: local runtime cannot fetch official APK (DNS failure), no Android emulator on local Linux. Official documentation is not pixel evidence. |
| Navigation/feed | NOT MATCHED: feed and header/profile navigation require implementation and API evidence. |
| Catalog, search, bookmarks, history, video | Upstream code exists; live tests not yet performed. |
| Notifications/downloads | NOT VERIFIED. |
| iPhone install, persistence | NOT RUN: physical device not available. |
| Release | BLOCKED until verified gates. No claim of 1.0. |

Do not add unrelated features or redesign; do not publish proprietary assets or credentials. The security patch is a separate workstream; merge only after CI and review.