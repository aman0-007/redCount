import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';

/// Short advice for donors.
class DonationTips extends StatelessWidget {
  const DonationTips({super.key});

  static const _topics = [
    (
      icon: Icons.restaurant,
      title: 'Before you donate',
      tips: [
        'Sleep well the night before.',
        'Eat a normal meal and drink plenty of water.',
        'Bring an identity card.',
        'Tell the staff about any illness or medicine.',
      ],
    ),
    (
      icon: Icons.self_improvement,
      title: 'After you donate',
      tips: [
        'Rest for a while and have the snack you are given.',
        'Drink extra water for the rest of the day.',
        'Avoid heavy lifting and hard exercise that day.',
        'If you feel dizzy, lie down and raise your legs.',
      ],
    ),
  ];

  @override
  Widget build(BuildContext context) => Column(
        children: [
          for (final topic in _topics)
            Card(
              clipBehavior: Clip.antiAlias,
              child: ExpansionTile(
                shape: const Border(),
                leading: Icon(topic.icon, color: AppColors.primary),
                title: Text(topic.title),
                expandedCrossAxisAlignment: CrossAxisAlignment.start,
                childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                children: [
                  for (final tip in topic.tips)
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text('•  $tip'),
                    ),
                ],
              ),
            ),
        ],
      );
}
