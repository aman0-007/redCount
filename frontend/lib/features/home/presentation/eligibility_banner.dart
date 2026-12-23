import 'package:flutter/material.dart';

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
          Colors.green.shade700,
        ),
      Eligibility.notEligible => (
          'You cannot donate right now',
          Icons.cancel,
          Colors.red.shade700,
        ),
      Eligibility.pending => (
          'Check your eligibility to donate',
          Icons.arrow_forward_ios,
          Colors.black,
        ),
    };
    return Card(
      child: ListTile(
        title: Text(
          text,
          style: TextStyle(color: color, fontWeight: FontWeight.bold),
        ),
        subtitle: donor.eligibility == Eligibility.pending
            ? null
            : const Text('Tap to check again'),
        trailing: Icon(icon, color: color),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => EligibilityPage(donor: donor)),
        ),
      ),
    );
  }
}
