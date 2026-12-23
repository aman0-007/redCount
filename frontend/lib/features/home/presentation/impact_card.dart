import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/medical/medical_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/dates.dart';
import '../../donors/data/donor.dart';
import '../../session/session.dart';

/// What the donor has done so far, and when they may give again.
class ImpactCard extends StatelessWidget {
  const ImpactCard({super.key, required this.donor});

  final Donor donor;

  @override
  Widget build(BuildContext context) {
    final session = context.read<Session>();
    return Card(
      margin: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: ListenableBuilder(
          listenable:
              Listenable.merge([session.applications, session.responses]),
          builder: (context, _) {
            final donations = session.donations;
            final last = donations?.last;
            final next =
                last == null ? null : nextDonationDate(last, donor.gender);
            final mustWait = next != null && next.isAfter(DateTime.now());
            return Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _Fact(
                  icon: Icons.favorite,
                  value: '${donations?.count ?? '–'}',
                  label: 'Lives saved',
                ),
                _Fact(
                  icon: Icons.water_drop,
                  value: donations == null
                      ? '–'
                      : last == null
                          ? 'None yet'
                          : formatDate(last),
                  label: 'Last donation',
                ),
                _Fact(
                  icon: Icons.event_available,
                  value: donations == null
                      ? '–'
                      : mustWait
                          ? formatDate(next)
                          : donor.eligibility == Eligibility.notEligible
                              ? 'Not now'
                              : 'Any time',
                  label: 'Next donation',
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact({required this.icon, required this.value, required this.label});

  final IconData icon;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) => Expanded(
        child: Column(
          children: [
            Icon(icon, color: AppColors.primary),
            const SizedBox(height: 6),
            FittedBox(
              child: Text(
                value,
                style:
                    const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            Text(
              label,
              style: const TextStyle(color: AppColors.muted, fontSize: 12),
            ),
          ],
        ),
      );
}
