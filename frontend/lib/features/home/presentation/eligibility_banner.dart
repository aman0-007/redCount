import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../donors/data/donor.dart';
import '../../eligibility/presentation/eligibility_page.dart';

/// Shows the last self-check result. A new check opens a week later.
class EligibilityBanner extends StatelessWidget {
  const EligibilityBanner({super.key, required this.donor});

  final Donor donor;

  @override
  Widget build(BuildContext context) {
    final (text, icon, color) = switch (donor.eligibility) {
      Eligibility.eligible => (
          'You can apply to donate blood',
          Icons.check_circle,
          AppColors.success,
        ),
      Eligibility.notEligible => (
          'You cannot donate right now',
          Icons.cancel,
          AppColors.primary,
        ),
      Eligibility.pending => (
          'Check your eligibility to donate',
          Icons.assignment,
          AppColors.warning,
        ),
    };
    final next = donor.nextSelfCheck;
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(
          text,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
        subtitle: Text(
          next != null
              ? 'Next check: ${formatDateTime(next)}'
              : donor.eligibility == Eligibility.pending
                  ? 'Four quick questions'
                  : 'Tap to check again',
        ),
        leading: Icon(icon, color: color, size: 32),
        trailing: Icon(next == null ? Icons.chevron_right : Icons.lock_clock),
        onTap: next != null
            ? null
            : () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => EligibilityPage(donor: donor),
                  ),
                ),
      ),
    );
  }
}
