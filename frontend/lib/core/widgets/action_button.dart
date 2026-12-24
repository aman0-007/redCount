import 'package:material_ui/material_ui.dart';

import '../backend/app_exception.dart';
import 'messages.dart';

/// A quieter [ActionButton], for things people rarely need.
class ActionLink extends ActionButton {
  const ActionLink({super.key, required super.label, required super.onPressed})
    : super._link();
}

/// Runs [onPressed], ignores further taps until it finishes, and shows any
/// error. Every button that talks to the backend uses this.
class ActionButton extends StatefulWidget {
  const ActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.outlined = false,
  }) : _isLink = false;

  const ActionButton._link({
    super.key,
    required this.label,
    required this.onPressed,
  }) : outlined = false,
       _isLink = true;

  final String label;
  final Future<void> Function()? onPressed;
  final bool outlined;
  final bool _isLink;

  @override
  State<ActionButton> createState() => _ActionButtonState();
}

class _ActionButtonState extends State<ActionButton> {
  bool _busy = false;

  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } on Exception catch (error, stack) {
      if (error is! AppException) {
        // Expected problems are AppExceptions. Anything else goes to the crash
        // reports, see main.dart.
        FlutterError.reportError(
          FlutterErrorDetails(
            exception: error,
            stack: stack,
            library: 'RedCount',
            context: ErrorDescription('while running "${widget.label}"'),
          ),
        );
      }
      if (mounted) showMessage(context, userMessage(error), isError: true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final onPressed = _busy || widget.onPressed == null ? null : _run;
    final child = _busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(strokeWidth: 2),
          )
        : Text(widget.label);
    if (widget._isLink) return TextButton(onPressed: onPressed, child: child);
    return widget.outlined
        ? OutlinedButton(onPressed: onPressed, child: child)
        : FilledButton(onPressed: onPressed, child: child);
  }
}
