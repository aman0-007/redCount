import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// One detail in an [InfoCard]. Null and empty texts are left out.
class InfoLine {
  const InfoLine(this.icon, this.text);

  final IconData icon;
  final String? text;
}

/// The list card used across the app: title, details, badge and actions.
class InfoCard extends StatelessWidget {
  const InfoCard({
    super.key,
    required this.title,
    this.lines = const [],
    this.badge,
    this.badgeColor = AppColors.primary,
    this.onTap,
    this.actions = const [],
  });

  final String title;
  final List<InfoLine> lines;
  final String? badge;
  final Color badgeColor;
  final VoidCallback? onTap;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (badge != null) _Badge(badge!, badgeColor),
                    if (onTap != null)
                      const Icon(Icons.chevron_right, color: AppColors.muted),
                  ],
                ),
                for (final line in lines)
                  if (line.text != null && line.text!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(line.icon, size: 18, color: AppColors.primary),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              line.text!,
                              style: const TextStyle(color: AppColors.muted),
                            ),
                          ),
                        ],
                      ),
                    ),
                for (final action in actions)
                  Padding(
                    padding: const EdgeInsets.only(top: 14),
                    child: action,
                  ),
              ],
            ),
          ),
        ),
      );
}

class _Badge extends StatelessWidget {
  const _Badge(this.text, this.color);

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        decoration: BoxDecoration(
          color: color,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          text,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
}
