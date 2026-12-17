# Authentication session migration
Original APK supplies the actual auth/signIn method and form field names. Response shape (code, profile.id, profile.login, profileToken.token) is corroborated by the public unofficial schema at https://github.com/AniX-org/anixart-api-docs/blob/master/base.yaml and AnixartJS-typeconv/profile.yaml. Response shape and status code semantics are not yet confirmed against live 10.5 service. No API origin is configured or assumed in this module.

Implemented independent Swift account session actor, rejecting incomplete/error responses, Keychain adapter, session restoration and sign-out invalidation of in-flight sign-in. Test fixtures are synthetic; no actual account or credentials. Tests must pass on the current revision; physical device Keychain lifecycle remains pending.

Previous portable CI run 50180253224: 12/12 passed at 6bfd218e370e16119ef224e2ecc3f019c33b152d. Apple SDK build is still queued. No 1.0 release or functioning application is claimed.
