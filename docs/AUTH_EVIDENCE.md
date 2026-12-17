# Original 10.5 authentication evidence
Android run 50176026348, artifact 17171249249: guest screen at 1170×2532 px, density 480. Five sign-in choices in original order: Yandex, VK, Telegram, Google, email/nickname. Registration below. Geometry converted by 3 to iPhone 14 logical 390×844 reference coordinates and covered by tests. This is not pixel evidence for colors, logo, typography or actual UIKit rendering.

Original API run 50179727630: POST auth/signIn with Retrofit Field login and password. Native form encoder preserves credentials exactly and does not put them in URL. Request builder verified only by unit tests; live server, host selection, success/error/2FA response schemas, registration and provider OAuth remain unverified. No tokens, passwords or proprietary assets are stored in the repository.

Implementation does not use AniSaturn. Platform code is independently authored; does not claim original source recovery.
