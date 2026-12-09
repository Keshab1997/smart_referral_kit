import 'dart:math';

/// A9-character invite code:8 data characters plus1 checksum character.
///
/// * Data alphabet: [alphabet] — Crockford Base32 style, upper case,
///   no `I`, `L`, `O`, `U`.
/// * Checksum: `checksumAlphabet` (37 symbols). With each data character
///   read as its index `i` in [alphabet] and position `p` (1…8):
///   `checksum = (Σ index × p) mod 37`.
///
/// [value] is stored in canonical form (upper case, no separators).
/// Use [tryParse] to validate and normalize arbitrary user input.
class InviteCode {
  const InviteCode(this.value);

  /// The32-symbol data alphabet (Crockford Base32 style).
  static const String alphabet = '0123456789ABCDEFGHJKMNPQRSTVWXYZ';

  /// The37-symbol checksum alphabet: [alphabet] plus `*~$=+`.
  /// The extra symbols only ever appear in the checksum position.
  static const String checksumAlphabet = '$alphabet*~\$=+';

  /// Number of data characters (excluding the checksum).
  static const int dataLength = 8;

  /// Canonical code length: [dataLength] data +1 checksum.
  static const int length = dataLength + 1;

  /// The canonical (upper-case, separator-free) code.
  final String value;

  /// Strips spaces and dashes and upper-cases [raw].
  static String normalize(String raw) =>
      raw.replaceAll(RegExp(r'[\s-]'), '').toUpperCase();

  /// Generates a fresh valid code. Pass [random] for deterministic output.
  static InviteCode generate({Random? random}) {
    final rng = random ?? Random();
    final data = StringBuffer();
    for (var i = 0; i < dataLength; i++) {
      data.write(alphabet[rng.nextInt(alphabet.length)]);
    }
    final body = data.toString();
    return InviteCode('$body${_checksumChar(body)}');
  }

  static String _checksumChar(String data) {
    var sum = 0;
    for (var i = 0; i < data.length; i++) {
      sum += alphabet.indexOf(data[i]) * (i + 1);
    }
    return checksumAlphabet[sum % 37];
  }

  /// True when [value] has the right length, alphabet and checksum.
  bool get isValid {
    if (value.length != length) return false;
    final data = value.substring(0, dataLength);
    for (final ch in data.split('')) {
      if (!alphabet.contains(ch)) return false;
    }
    if (!checksumAlphabet.contains(value[dataLength])) return false;
    return _checksumChar(data) == value[dataLength];
  }

  /// Parses [raw] (tolerating case, spaces and dashes) or returns `null`.
  static InviteCode? tryParse(String raw) {
    final code = InviteCode(normalize(raw));
    return code.isValid ? code : null;
  }

  @override
  String toString() => value;

  @override
  bool operator ==(Object other) =>
      other is InviteCode && other.value == value;

  @override
  int get hashCode => value.hashCode;
}
