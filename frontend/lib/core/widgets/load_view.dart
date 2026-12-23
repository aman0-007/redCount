import 'package:flutter/material.dart';

import '../backend/app_exception.dart';
import 'stream_view.dart';

/// Loading and error states for data that is loaded once.
class LoadView<T> extends StatelessWidget {
  const LoadView({super.key, required this.future, required this.builder});

  final Future<T> future;
  final Widget Function(BuildContext context, T data) builder;

  @override
  Widget build(BuildContext context) => FutureBuilder<T>(
        future: future,
        builder: (context, snapshot) {
          if (snapshot.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            debugPrint('Could not load: ${snapshot.error}');
            return CenteredMessage(userMessage(snapshot.error!));
          }
          return builder(context, snapshot.data as T);
        },
      );
}
