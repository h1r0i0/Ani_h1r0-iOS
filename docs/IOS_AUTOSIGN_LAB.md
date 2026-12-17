# iOS AutoSign lab

This branch is an experiment, not a release. No original APK, TikTok binary, Apple credentials, private pairing records or real provisioning profiles may be uploaded.

CI performs Swift tests, device ARM64 IPA packaging, ad-hoc signing twice (NOT Apple development provisioning), simulator build/install/launch/reinstall, preservation of a test file in the simulator data container, and screenshot capture. The scheduler model tests expiry, partial failures, retries, expired signer, and VPN restoration. A simulator cannot validate Apple Personal Team provisioning, actual SideStore installation, physical device VPN or locked-screen Shortcuts execution.

## Physical acceptance on iPhone
1. Install SideStore via its documented setup or evaluate siboot on iOS 27+ if no computer is available (third-party, not verified here). Use only upstream sources; no credentials in CI. See https://docs.sidestore.io/docs/installation/install and https://github.com/FrizzleM/siboot .
2. Enable Developer Mode and confirm on device. Pair and configure the compatible loopback VPN; manually refresh SideStore immediately.
3. Install the Anixart unsigned IPA from the successful build, then a trusted user-supplied TikTok iOS IPA. Check actual app/extension quotas, launch and login.
4. In Shortcuts make a personal Time of Day automation, daily 04:00, Run Immediately, with compatible VPN connection and SideStore Refresh All Apps action if exposed in this installed build. Test manually first. Check actual expiry for every app; do not mistake Shortcut completion for successful renewal. Optional retry at 08:00 and 12:00, with notifications enabled. Do not disable unrelated VPN blindly; restore prior state only where observable and supported.
5. Test with PC off, Wi-Fi connected, screen locked, SideStore foreground/background/force-quit as separate cases; test offline and recovery, reboot, app data/login and all three app expiry dates. Observe at least 8 days with real renewals before declaring autonomous operation.
6. If the signer expires, reinstall using the original setup without deleting the apps first if supported. Never change device time to fake a renewal.

No guarantee that iOS will run a Shortcut while locked or that all three IPAs will sign. Free Personal Team profiles last seven days, and app extensions can exhaust additional App IDs. No genuine Apple signature, real phone or automation execution is claimed by CI.
