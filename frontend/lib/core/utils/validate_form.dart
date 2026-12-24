import 'package:flutter/widgets.dart';

/// Checks every field. Scrolls to the first mistake, which may be off screen.
bool validateForm(GlobalKey<FormState> form) {
  FocusManager.instance.primaryFocus?.unfocus();
  final mistakes = form.currentState!.validateGranularly();
  if (mistakes.isEmpty) return true;
  Scrollable.ensureVisible(
    mistakes.first.context,
    alignment: 0.2,
    duration: const Duration(milliseconds: 300),
    curve: Curves.easeOut,
  );
  return false;
}
