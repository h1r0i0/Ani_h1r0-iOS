# Direct original Anixart port
The sole reference is official Android Anixart 10.5, SHA-256 0116d39086b1cf6fa5362f0c14e655efda2103955c1f7c9d5e83099ea6209f66. No AniSaturn code is accepted as implementation of the original port. Existing branches are archived experiments, not release candidates.

## Verified
Original APK version/signature inventory and guest launch: https://github.com/h1r0i0/Ani_h1r0-iOS/actions/runs/50176026285 and https://github.com/h1r0i0/Ani_h1r0-iOS/actions/runs/50176026348 (11 accessible controls at startup).

## Current work
Read-only DEX type/dependency inventory and private temporary JADX feasibility check. Only aggregate metadata leaves the runner; no APK, extracted source, raw decompiler logs, resources or credentials. JADX is pinned and verified by SHA-256. A successful decompilation does not reconstruct a complete source project or confer redistribution rights.

## Source-port gate
Identify actual original source project and applicable rights. Preserve original business logic and UI. Replace only Android-specific APIs when evidence supports the mapping: Activity/Fragment -> UIKit view/controller lifecycle; Android storage -> iOS sandbox/Keychain as appropriate; Android media -> AVFoundation; Android background services -> supported iOS execution mechanisms. These are conditional design mappings, not claims about dependencies actually observed.
No guessed UI, third-party app fork, fake 1.0 or public distribution of closed code. Direct port remains blocked until the original implementation can be appropriately accessed, adapted and verified.
