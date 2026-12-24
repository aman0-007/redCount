import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../core/connection.dart';
import '../core/theme/app_theme.dart';

/// Puts a bar below the whole app while the phone is offline.
class OfflineBanner extends StatefulWidget {
  const OfflineBanner({super.key, required this.child});

  final Widget child;

  @override
  State<OfflineBanner> createState() => _OfflineBannerState();
}

class _OfflineBannerState extends State<OfflineBanner> {
  late final Stream<bool> _isOnline = context.read<Connection>().isOnline;

  @override
  Widget build(BuildContext context) => StreamBuilder(
    stream: _isOnline,
    initialData: true,
    builder: (context, isOnline) {
      final media = MediaQuery.of(context);
      // Not above the keyboard, where space is short.
      final isShown = !(isOnline.data ?? true) && media.viewInsets.bottom == 0;
      return Column(
        children: [
          Expanded(
            child: MediaQuery.removePadding(
              context: context,
              removeBottom: isShown,
              child: widget.child,
            ),
          ),
          if (isShown)
            Material(
              color: AppColors.dark,
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  16,
                  8,
                  16,
                  8 + media.padding.bottom,
                ),
                child: const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.wifi_off, size: 18, color: Colors.white),
                    SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'No internet. You may see older information.',
                        style: TextStyle(color: Colors.white),
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      );
    },
  );
}
