import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../donors/data/donor.dart';
import '../../eligibility/presentation/eligibility_page.dart';

/// Shows the last self-check result. Tapping always allows a new check.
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
    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: ListTile(
        title: Text(
          text,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
        subtitle: donor.eligibility == Eligibility.pending
            ? const Text('Four quick questions')
            : const Text('Tap to check again'),
        leading: Icon(icon, color: color, size: 32),
        trailing: const Icon(Icons.chevron_right),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EligibilityPage(donor: donor)),
        ),
      ),
    );
  }
}
