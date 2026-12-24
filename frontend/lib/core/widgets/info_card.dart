import 'package:material_ui/material_ui.dart';

import '../backend/app_exception.dart';
import '../location/geo_location.dart';
import '../theme/app_theme.dart';
import '../utils/open_apps.dart';
import 'messages.dart';

/// One detail in an [InfoCard]. Null and empty texts are left out.
class InfoLine {
  const InfoLine(this.icon, this.text) : _opens = _Opens.nothing, _place = null;

  /// Tap to call.
  const InfoLine.phone(this.text)
    : icon = Icons.phone,
      _opens = _Opens.call,
      _place = null;

  /// Tap to write.
  const InfoLine.email(this.text)
    : icon = Icons.mail,
      _opens = _Opens.email,
      _place = null;

  /// Tap for the way there, when the place is known.
  const InfoLine.address(this.text, this._place)
    : icon = Icons.place,
      _opens = _place == null ? _Opens.nothing : _Opens.directions;

  final IconData icon;
  final String? text;
  final _Opens _opens;
  final GeoLocation? _place;

  Future<void> _open() => switch (_opens) {
    _Opens.nothing => Future.value(),
    _Opens.call => callNumber(text!),
    _Opens.email => writeEmail(text!),
    _Opens.directions => openDirections(_place!),
  };
}

enum _Opens {
  nothing(''),
  call('Call'),
  email('Write an email'),
  directions('Show the way');

  const _Opens(this.label);

  /// For screen readers.
  final String label;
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
              if (line.text != null && line.text!.isNotEmpty) _Line(line),
            for (final action in actions)
              Padding(padding: const EdgeInsets.only(top: 14), child: action),
          ],
        ),
      ),
    ),
  );
}

class _Line extends StatelessWidget {
  const _Line(this.line);

  final InfoLine line;

  Future<void> _tap(BuildContext context) async {
    try {
      await line._open();
    } on AppException catch (error) {
      if (context.mounted) showMessage(context, error.message, isError: true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final canOpen = line._opens != _Opens.nothing;
    final row = Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(line.icon, size: 18, color: AppColors.primary),
        const SizedBox(width: 10),
        Expanded(
          child: Text(
            line.text!,
            style: canOpen
                ? const TextStyle(
                    color: AppColors.primary,
                    fontWeight: FontWeight.w600,
                  )
                : const TextStyle(color: AppColors.muted),
          ),
        ),
        if (line._opens == _Opens.directions)
          const Icon(Icons.directions, size: 20, color: AppColors.primary),
      ],
    );
    if (!canOpen) {
      return Padding(padding: const EdgeInsets.only(top: 8), child: row);
    }
    return Semantics(
      button: true,
      label: line._opens.label,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: () => _tap(context),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: row,
        ),
      ),
    );
  }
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
      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
    ),
  );
}
