import 'invite_code.dart';

/// An invite extracted from a link by [InviteLinkParser].
class ParsedInvite {
  const ParsedInvite({required this.code, required this.source});

  /// The normalized, checksum-valid code.
  final String code;

  /// Which link form matched: `scheme`, `path`, `query` or `bare`.
  final String source;
}

/// Pure-string invite-link parser — no network, no platform behaviour.
///
/// Supported forms (first match wins):
///
/// | Form | Example | [ParsedInvite.source] |
/// |------|---------|------------------------|
/// | custom scheme | `myapp://invite/CODE` | `scheme` |
/// | HTTPS path | `https://host/invite/CODE` | `path` |
/// | query param | `https://host/?invite=CODE` | `query` |
/// | bare code | `CODE` | `bare` |
///
/// Returns `null` when no form carries a checksum-valid [InviteCode].
class InviteLinkParser {
  InviteLinkParser._();

  static const String sourceScheme = 'scheme';
  static const String sourcePath = 'path';
  static const String sourceQuery = 'query';
  static const String sourceBare = 'bare';

  static final RegExp _schemeInvite = RegExp(
    r'^[a-zA-Z][a-zA-Z0-9+.\-]*://invite/([^/?#]+)',
    caseSensitive: false,
  );
  static final RegExp _pathInvite = RegExp(
    r'^https?://[^/?#]+/invite/([^/?#]+)/?(?:[?#].*)?$',
    caseSensitive: false,
  );
  static final RegExp _queryInvite = RegExp(
    r'[?&]invite=([^&#]+)',
    caseSensitive: false,
  );

  /// Parses [url] into a [ParsedInvite], or `null` if it carries no valid code.
  static ParsedInvite? parse(String url) {
    final trimmed = url.trim();
    if (trimmed.isEmpty) return null;

    final schemeMatch = _schemeInvite.firstMatch(trimmed);
    if (schemeMatch != null) {
      return _make(schemeMatch.group(1)!, sourceScheme);
    }

    final pathMatch = _pathInvite.firstMatch(trimmed);
    if (pathMatch != null) {
      return _make(pathMatch.group(1)!, sourcePath);
    }

    final queryMatch = _queryInvite.firstMatch(trimmed);
    if (queryMatch != null) {
      return _make(queryMatch.group(1)!, sourceQuery);
    }

    return _make(trimmed, sourceBare);
  }

  static ParsedInvite? _make(String rawCode, String source) {
    final code = InviteCode.tryParse(rawCode);
    if (code == null) return null;
    return ParsedInvite(code: code.value, source: source);
  }
}
