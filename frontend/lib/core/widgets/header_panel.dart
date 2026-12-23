import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Coloured area that continues the app bar at the top of a main page.
class HeaderPanel extends StatelessWidget {
  const HeaderPanel({
    super.key,
    required this.title,
    required this.subtitle,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        decoration: const BoxDecoration(
          color: AppColors.primary,
          borderRadius: BorderRadius.vertical(bottom: Radius.circular(28)),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(subtitle, style: const TextStyle(color: Colors.white)),
                ],
              ),
            ),
            if (trailing != null) ...[const SizedBox(width: 16), trailing!],
          ],
        ),
      );
}

/// White circle for a blood group, an initial or an icon on a [HeaderPanel].
class HeaderCircle extends StatelessWidget {
  const HeaderCircle({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => CircleAvatar(
        radius: 30,
        backgroundColor: Colors.white,
        foregroundColor: AppColors.primary,
        child: DefaultTextStyle.merge(
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          child: child,
        ),
      );
}
