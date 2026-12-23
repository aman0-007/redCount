import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import 'blood_info_data.dart';

class BloodInfoPage extends StatelessWidget {
  const BloodInfoPage({super.key});

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Blood groups')),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final info in bloodInfo)
              Card(
                clipBehavior: Clip.antiAlias,
                child: ExpansionTile(
                  leading: CircleAvatar(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    child: Text(info.group),
                  ),
                  title: Text(info.name),
                  expandedCrossAxisAlignment: CrossAxisAlignment.start,
                  childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  children: [
                    for (final fact in info.facts)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text('•  $fact'),
                      ),
                  ],
                ),
              ),
          ],
        ),
      );
}
