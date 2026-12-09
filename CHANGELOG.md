# Changelog

## 0.1.0 - 2026-12-08

Initial release of `smart_referral_kit`:

- **InviteCode**: 9-character Crockford-style codes (8 data + 1 mod-37 checksum) with `generate`, `tryParse`, `isValid`, and normalization of case/spaces/dashes.
- **InviteLinkParser**: pure-string parsing of `myapp://invite/CODE`, `https://host/invite/CODE`, `https://host/?invite=CODE` and bare codes into `ParsedInvite(code, source)`; invalid codes yield `null`.
- **buildInviteLink**: builds `<base>/invite/<code>`, or joins an existing query as `<base>&invite=<code>`.
- **ReferralStore**: `shared_preferences`-backed attribution with a stable per-user code and a `none → pending → converted` lifecycle (`ReferralStatus`).
- **Widgets**: `InviteCodeField` (formatted, validating input with submit callback) and `ReferralStatusCard` (themed status + inviter display).
