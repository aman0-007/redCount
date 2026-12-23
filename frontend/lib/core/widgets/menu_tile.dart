import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A tile that opens [page].
class MenuTile extends StatelessWidget {
  const MenuTile({
    super.key,
    required this.label,
    required this.hint,
    required this.icon,
    required this.page,
  });

  final String label;
  final String hint;

  /// An `Icon` or `Image`.
  final Widget icon;
  final Widget page;

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => page),
          ),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 56,
                  height: 56,
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: AppColors.tint,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: IconTheme.merge(
                    data: const IconThemeData(
                      color: AppColors.primary,
                      size: 30,
                    ),
                    child: icon,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  label,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  hint,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(color: AppColors.muted, fontSize: 12),
                ),
              ],
            ),
          ),
        ),
      );
}
