import 'package:material_ui/material_ui.dart';

import '../backend/app_exception.dart';
import '../state/shared_value.dart';
import 'centered_message.dart';
import 'skeleton_list.dart';

/// Shows shared data, with loading and error states.
class SharedView<T> extends StatelessWidget {
  const SharedView({
    super.key,
    required this.value,
    required this.builder,
    this.loading = const Center(child: CircularProgressIndicator()),
  });

  final SharedValue<T> value;
  final Widget Function(BuildContext context, T data) builder;

  /// Shown before there is any data.
  final Widget loading;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<AsyncSnapshot<T>>(
        valueListenable: value,
        builder: (context, snapshot, _) {
          if (snapshot.hasError) {
            return Column(
              mainAxisAlignment: MainAxisAlignment.center,
              mainAxisSize: MainAxisSize.min,
              children: [
                CenteredMessage(userMessage(snapshot.error!)),
                TextButton(
                  onPressed: value.refresh,
                  child: const Text('Try again'),
                ),
              ],
            );
          }
          // Not `hasData`, because null can be the answer.
          if (snapshot.connectionState == ConnectionState.none) {
            return loading;
          }
          return builder(context, snapshot.data as T);
        },
      );
}

/// Shows a shared list. [where] leaves items out without loading again.
class SharedListView<T> extends StatelessWidget {
  const SharedListView({
    super.key,
    required this.value,
    required this.itemBuilder,
    required this.emptyMessage,
    this.where,
  });

  final SharedValue<List<T>> value;
  final Widget Function(BuildContext context, T item) itemBuilder;
  final String emptyMessage;
  final bool Function(T item)? where;

  @override
  Widget build(BuildContext context) => SharedView<List<T>>(
    value: value,
    loading: const SkeletonList(),
    builder: (context, all) {
      final items = where == null ? all : all.where(where!).toList();
      if (items.isEmpty) return CenteredMessage(emptyMessage);
      return ListView.builder(
        padding: const EdgeInsets.all(16),
        keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
        itemCount: items.length,
        itemBuilder: (context, index) => itemBuilder(context, items[index]),
      );
    },
  );
}

/// App bar button for data that does not update by itself.
class RefreshButton extends StatefulWidget {
  const RefreshButton({super.key, required this.onRefresh});

  final Future<void> Function() onRefresh;

  @override
  State<RefreshButton> createState() => _RefreshButtonState();
}

class _RefreshButtonState extends State<RefreshButton> {
  bool _busy = false;

  Future<void> _refresh() async {
    setState(() => _busy = true);
    await widget.onRefresh();
    if (mounted) setState(() => _busy = false);
  }

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: 'Refresh',
    onPressed: _busy ? null : _refresh,
    icon: _busy
        ? const SizedBox.square(
            dimension: 20,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
        : const Icon(Icons.refresh),
  );
}
