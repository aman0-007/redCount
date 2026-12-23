import 'package:flutter/material.dart';

import '../backend/app_exception.dart';
import 'messages.dart';

/// App bar button that exports a list. Null disables it.
class ExportButton extends StatelessWidget {
  const ExportButton({super.key, required this.onExport});

  final Future<void> Function()? onExport;

  Future<void> _export(BuildContext context) async {
    try {
      await onExport!();
    } on Exception catch (error) {
      debugPrint('Export failed: $error');
      if (context.mounted) {
        showMessage(context, userMessage(error), isError: true);
      }
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: 'Export to Excel',
        icon: const Icon(Icons.download),
        onPressed: onExport == null ? null : () => _export(context),
      );
}
