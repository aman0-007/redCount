import 'package:material_ui/material_ui.dart';

import 'legal_page.dart';

/// The consent every new account must give before anything is stored.
class ConsentField extends StatelessWidget {
  const ConsentField({super.key});

  @override
  Widget build(BuildContext context) => FormField<bool>(
    initialValue: false,
    validator: (value) => value! ? null : 'Please read and accept this first',
    builder: (field) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        CheckboxListTile(
          value: field.value,
          onChanged: field.didChange,
          isError: field.hasError,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            'I am at least 18, accept the terms of use, and agree that '
            'RedCount stores my details, including health information, as '
            'the privacy policy describes.',
            style: TextStyle(fontSize: 14),
          ),
        ),
        const LegalLinks(),
        if (field.hasError)
          Text(
            field.errorText!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
      ],
    ),
  );
}

class LegalLinks extends StatelessWidget {
  const LegalLinks({super.key});

  @override
  Widget build(BuildContext context) => Wrap(
    alignment: WrapAlignment.center,
    children: [
      for (final text in LegalText.values)
        TextButton(
          onPressed: () => text.open(context),
          child: Text(text.title),
        ),
    ],
  );
}
