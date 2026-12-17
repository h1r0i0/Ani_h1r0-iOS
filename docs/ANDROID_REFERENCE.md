# Android reference workstream

Source: official download https://anixart-app.com/dl/anixart.apk (documented by https://anixart-app.com/faq). The inventory workflow fetches the official file in an ephemeral runner, verifies its APK signature and extracts only version/package/platform metadata and SHA-256 fingerprints. Neither the APK nor code/resources are uploaded. A successful signature check establishes internal signature integrity, not signer identity unless independently compared with a trusted known fingerprint.

The original UI is the design target. Use official FAQ and current reference version for screen-by-screen comparisons. Do not substitute the existing iOS UI for a 1:1 port. No authentication credentials or private information in this repository. No release-ready assertion from inventory alone.
