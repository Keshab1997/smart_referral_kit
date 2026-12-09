import 'package:shared_preferences/shared_preferences.dart';

import 'invite_code.dart';

/// Lifecycle of a referral attribution.
enum ReferralStatus {
  /// No inviter recorded yet.
  none,

  /// An inviter code was recorded; conversion not yet observed.
  pending,

  /// The invite was recorded and later converted.
  converted,
}

/// Offline-first referral attribution backed by `shared_preferences`.
///
/// * [ensureMyCode] — stable per-user invite code (generated once).
/// * [recordInviter] — stores the inviter (validated) and moves
///   [status] from [ReferralStatus.none] to [ReferralStatus.pending].
///   Never downgrades an already-[ReferralStatus.converted] store.
/// * [markConverted] — moves [status] to [ReferralStatus.converted]
///   (no-op when no inviter is recorded).
///
/// All keys are scoped under [storageKey], so multiple stores can
/// coexist in one preferences file.
class ReferralStore {
  ReferralStore({String storageKey = 'sr_store'}) : _prefix = storageKey;

  final String _prefix;

  String get _kMyCode => '${_prefix}_mycode';
  String get _kInviter => '${_prefix}_inviter';
  String get _kSource => '${_prefix}_source';
  String get _kStatus => '${_prefix}_status';

  /// Returns the user's stable code, generating and persisting one on
  /// first use (or regenerating if the stored value is corrupt).
  Future<String> ensureMyCode() async {
    final prefs = await SharedPreferences.getInstance();
    final existing = prefs.getString(_kMyCode);
    if (existing != null && InviteCode.tryParse(existing) != null) {
      return existing;
    }
    final code = InviteCode.generate();
    await prefs.setString(_kMyCode, code.value);
    return code.value;
  }

  /// Records [code] as the inviter (must be checksum-valid) and moves
  /// [status] to [ReferralStatus.pending] unless already converted.
  /// [source] is persisted for diagnostics.
  Future<void> recordInviter(String code, {String? source}) async {
    final parsed = InviteCode.tryParse(code);
    if (parsed == null) {
      throw ArgumentError.value(code, 'code', 'not a valid invite code');
    }
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kInviter, parsed.value);
    if (source != null) {
      await prefs.setString(_kSource, source);
    }
    final current = prefs.getString(_kStatus);
    if (current == null || current == ReferralStatus.none.name) {
      await prefs.setString(_kStatus, ReferralStatus.pending.name);
    }
  }

  /// Marks the recorded referral as converted (no-op without an inviter).
  Future<void> markConverted() async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getString(_kInviter) == null) return;
    await prefs.setString(_kStatus, ReferralStatus.converted.name);
  }

  /// The recorded inviter code, or `null`.
  Future<String?> get inviterCode async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_kInviter);
  }

  /// Current [ReferralStatus] (defaults to [ReferralStatus.none]).
  Future<ReferralStatus> get status async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_kStatus);
    return ReferralStatus.values.firstWhere(
      (s) => s.name == raw,
      orElse: () => ReferralStatus.none,
    );
  }
}
