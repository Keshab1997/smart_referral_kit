/// Builds an invite link for [code] on top of [base].
///
/// * Plain base → path form: `https://host` → `https://host/invite/CODE`
///   (a single trailing slash on [base] is normalised away).
/// * Base with a query → the invite param joins it:
///   `https://host/app?lang=en` → `https://host/app?lang=en&invite=CODE`.
///
/// Pure string assembly — no validation, no network.
String buildInviteLink(String code, {required String base}) {
  final trimmed = base.trim();
  if (trimmed.contains('?')) {
    if (trimmed.endsWith('?') || trimmed.endsWith('&')) {
      return '${trimmed}invite=$code';
    }
    return '$trimmed&invite=$code';
  }
  final stem = trimmed.endsWith('/')
      ? trimmed.substring(0, trimmed.length - 1)
      : trimmed;
  return '$stem/invite/$code';
}
