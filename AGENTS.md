# AGENTS.md — `smart_referral_kit`

## Package Overview
`smart_referral_kit` is an offline-first Flutter package providing:
- `InviteCode`: 9-char Crockford-style invite codes (8 data + 1 mod-37 checksum) with `generate` / `tryParse` / `isValid` / normalization
- `InviteLinkParser`: pure-string parsing of invite links (`scheme://invite/CODE`, `https://host/invite/CODE`, `https://host/?invite=CODE`, bare CODE) → `ParsedInvite(code, source)`
- `buildInviteLink`: builds `<base>/invite/<code>` (or joins an existing query with `&invite=<code>`)
- `ReferralStore` + `ReferralStatus`: `shared_preferences`-backed attribution (`none → pending → converted`), keys scoped by `storageKey`
- Widgets: `InviteCodeField` (formatted + validating input), `ReferralStatusCard` (status + inviter)

## Guardrails
- **Zero network and zero custom platform channels** — links are parsed/built as plain strings; sharing is the host app's job. The only dependency is `shared_preferences` (persistence).
- No hardcoded colours (`Color(0x…)` anywhere) — widgets take all colours from `Theme.of(context).colorScheme`.
- Codes are validated by checksum (`mod 37` over the Crockford-style alphabet) — never accept unparsed codes into `ReferralStore.recordInviter`.
- Run `python3 tool/preflight.py`, `flutter analyze --fatal-infos`, and `flutter test` before pushing.
