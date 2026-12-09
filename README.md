# `smart_referral_kit`

Offline-first **invite codes, referral attribution and deep-link invite parsing** for Flutter — pure string operations, zero network, zero custom platform channels. Your app owns sharing; this kit only *builds* and *reads* invite links.

---

## Features

- **Invite codes (`InviteCode`)**: 9-character Crockford-style codes (8 data + 1 checksum), `generate` / `tryParse`, tolerant normalization (case, spaces, dashes).
- **Link parsing (`InviteLinkParser`)**: reads every common invite-link shape — custom scheme, HTTPS path, query parameter, or a bare code — with zero URL dependencies.
- **Link building (`buildInviteLink`)**: `https://host/invite/CODE`, or joins an existing query (`…?lang=en&invite=CODE`).
- **Attribution store (`ReferralStore`)**: `shared_preferences`-backed `none → pending → converted` lifecycle with a stable per-user code.
- **Widgets**: `InviteCodeField` (formatted, validating input) and `ReferralStatusCard` (status + inviter), themed via `Theme.of` only.

---

## Installation

```yaml
dependencies:
  smart_referral_kit:
    git:
      url: https://github.com/Keshab1997/smart_referral_kit.git
```

---

## Link formats

| Input example | Form | `ParsedInvite.source` |
| --- | --- | --- |
| `myapp://invite/ABCD-EFGH-A` | custom-scheme deep link | `scheme` |
| `https://example.com/invite/ABCD-EFGH-A` | HTTPS path | `path` |
| `https://example.com/invite/ABCD-EFGH-A/` | HTTPS path (trailing `/`) | `path` |
| `https://example.com/?invite=ABCD-EFGH-A` | HTTPS query parameter | `query` |
| `https://example.com/app?ref=x&invite=ABCD-EFGH-A` | query parameter among others | `query` |
| `ABCD-EFGH-A` (also lowercase / spaced / dashed) | bare code | `bare` |

Anything else — wrong paths, bad checksums, unrelated URLs, empty strings — returns `null`. The code inside a link must be a **valid** invite code.

---

## Checksum scheme

- **Alphabet (data):** `0123456789ABCDEFGHJKMNPQRSTVWXYZ` — Crockford Base32 style, upper case, no `I`, `L`, `O`, `U`.
- **Shape:** 8 data characters + 1 checksum character (9 total).
- **Checksum alphabet:** the 32 data symbols plus `*~$=+` (37 symbols) — the extra symbols only ever appear in the checksum position.
- **Formula:** read each data character as its index in the data alphabet, weight by position `p = 1…8`:

  ```
  checksum = (Σ index(char) × p) mod 37
  ```

  The checksum character is `checksumAlphabet[checksum]`.
- **Example:** `ABCDEFGHA` — indices `10,11,12,13,14,15,16,17` weighted `1…8` sum to `528`; `528 mod 37 = 10` → `A`.
- **Normalization** before validation: strip spaces and dashes, upper-case.

---

## Quick examples

```dart
import 'package:smart_referral_kit/smart_referral_kit.dart';

//1. Codes
final code = InviteCode.generate();          // fresh9-char code
InviteCode.tryParse(' abcd-efgh-a ');        // → InviteCode('ABCDEFGHA') or null

//2. Build & parse links
final link = buildInviteLink(code.value, base: 'https://example.com');
final parsed = InviteLinkParser.parse(link); // ParsedInvite(code: …, source: 'path')

//3. Attribution store
final store = ReferralStore();               // storageKey: 'sr_store' by default
await store.ensureMyCode();                  // stable personal code
await store.recordInviter(parsed!.code, source: 'link'); // status → pending
await store.markConverted();                 // status → converted

//4. Widgets
InviteCodeField(onSubmit: (c) => print(c.value));
ReferralStatusCard(status: ReferralStatus.pending, inviterCode: 'ABCDEFGHA');
```

---

## Scope

- **Zero network** — nothing is ever fetched; invite links are plain strings.
- **Zero custom platform channels** — persistence goes through `shared_preferences` (the single dependency); parsing and building are pure Dart.
- **Sharing is the app's job** — the kit builds the link text; your app decides how to share it.

---

## License

MIT © Keshab Sarkar
