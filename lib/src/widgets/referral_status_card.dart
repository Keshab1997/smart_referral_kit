import 'package:flutter/material.dart';

import '../referral_store.dart';

/// Compact status card for the referral lifecycle.
///
/// Shows a themed icon + label for [status] and, when [inviterCode] is
/// provided, the recorded inviter. All colours come from
/// `Theme.of(context).colorScheme` — no hardcoded values.
class ReferralStatusCard extends StatelessWidget {
  const ReferralStatusCard({super.key, required this.status, this.inviterCode});

  final ReferralStatus status;

  /// Optional inviter code to display under the label.
  final String? inviterCode;

  /// Human-readable label for each status.
  static String labelFor(ReferralStatus status) => switch (status) {
        ReferralStatus.none => 'No referral yet',
        ReferralStatus.pending => 'Referral pending',
        ReferralStatus.converted => 'Referral converted',
      };

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (icon, tint) = switch (status) {
      ReferralStatus.none => (Icons.link_off_rounded, scheme.outline),
      ReferralStatus.pending => (Icons.person_add_alt_1_rounded, scheme.primary),
      ReferralStatus.converted => (Icons.verified_rounded, scheme.tertiary),
    };
    return Card(
      child: ListTile(
        leading: Icon(icon, color: tint),
        title: Text(labelFor(status)),
        subtitle: inviterCode == null ? null : Text('Invited by $inviterCode'),
      ),
    );
  }
}
