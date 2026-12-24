import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/widgets/centered_message.dart';

/// The texts are in `assets/legal`, so that GitHub can show them as web pages.
enum LegalText {
  privacy('Privacy policy', 'assets/legal/privacy.md'),
  terms('Terms of use', 'assets/legal/terms.md');

  const LegalText(this.title, this.asset);

  final String title;
  final String asset;

  void open(BuildContext context) => Navigator.push(
    context,
    MaterialPageRoute(builder: (_) => LegalPage(this)),
  );
}

class LegalPage extends StatefulWidget {
  const LegalPage(this.text, {super.key});

  final LegalText text;

  @override
  State<LegalPage> createState() => _LegalPageState();
}

class _LegalPageState extends State<LegalPage> {
  late final Future<String> _text = rootBundle.loadString(widget.text.asset);

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: Text(widget.text.title)),
    body: FutureBuilder(
      future: _text,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return const CenteredMessage('This page could not be opened.');
        }
        final lines = [
          for (final line in (snapshot.data ?? '').split('\n'))
            // The title is already in the app bar.
            if (line.isNotEmpty && !line.startsWith('# ')) line,
        ];
        return SelectionArea(
          child: ListView(
            padding: const EdgeInsets.all(20),
            children: [for (final line in lines) _Line(line)],
          ),
        );
      },
    ),
  );
}

/// Knows only the Markdown these texts use: `## `, `- ` and `**bold**`.
class _Line extends StatelessWidget {
  const _Line(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    if (text.startsWith('## ')) {
      return Padding(
        padding: const EdgeInsets.only(top: 16, bottom: 8),
        child: Text(
          text.substring(3),
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.bold),
        ),
      );
    }
    final isBullet = text.startsWith('- ');
    // Splitting at ** leaves the bold parts at the odd positions.
    final parts = (isBullet ? text.substring(2) : text).split('**');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (isBullet) const Text('•  '),
          Expanded(
            child: Text.rich(
              TextSpan(
                children: [
                  for (final (index, part) in parts.indexed)
                    TextSpan(
                      text: part,
                      style: index.isOdd
                          ? const TextStyle(fontWeight: FontWeight.bold)
                          : null,
                    ),
                ],
              ),
              style: const TextStyle(height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}
