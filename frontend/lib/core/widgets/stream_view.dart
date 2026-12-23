import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Shows loading, error and empty states for a list coming from a stream.
///
/// Create the stream once (for example in `initState`), not in `build`.
class StreamListView<T> extends StatelessWidget {
  const StreamListView({
    super.key,
    required this.stream,
    required this.itemBuilder,
    required this.emptyMessage,
    this.where,
  });

  final Stream<List<T>> stream;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyMessage;
  final bool Function(T item)? where;

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<List<T>>(
      stream: stream,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          debugPrint('Could not load list: ${snapshot.error}');
          return const CenteredMessage('Could not load. Please try again.');
        }
        final data = snapshot.data;
        if (data == null) {
          return const Center(child: CircularProgressIndicator());
        }
        final items = where == null ? data : data.where(where!).toList();
        if (items.isEmpty) return CenteredMessage(emptyMessage);
        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: items.length,
          itemBuilder: (context, index) => itemBuilder(context, items[index]),
        );
      },
    );
  }
}

class CenteredMessage extends StatelessWidget {
  const CenteredMessage(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) => Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.water_drop_outlined,
                size: 56,
                color: AppColors.primary,
              ),
              const SizedBox(height: 12),
              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 16),
              ),
            ],
          ),
        ),
      );
}
