import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/medical/medical_policy.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/messages.dart';
import '../../donors/data/donor.dart';
import '../../donors/data/donor_repository.dart';

class _Question {
  const _Question(this.text, [this.items = const []]);

  final String text;
  final List<String> items;
}

const _questions = [
  _Question('Is your weight less than 45 kg?'),
  _Question('Are you suffering from any of the below?', [
    'Transmittable disease',
    'Asthma',
    'Cardiac arrest',
    'Hypertension',
    'Blood pressure',
    'Diabetes',
    'Cancer',
  ]),
  _Question('Have you had a tattoo in the last 6 months?'),
  _Question('Have you had an immunisation in the past month?'),
];

/// Collects one answer per question.
class EligibilityPage extends StatefulWidget {
  const EligibilityPage({super.key, required this.donor});

  final Donor donor;

  @override
  State<EligibilityPage> createState() => _EligibilityPageState();
}

class _EligibilityPageState extends State<EligibilityPage> {
  /// Answers given so far, in question order.
  final List<bool> _answers = [];

  Future<void> _submit() async {
    final result = await context.read<DonorRepository>().submitEligibility(
          widget.donor,
          EligibilityAnswers(
            underweight: _answers[0],
            hasListedCondition: _answers[1],
            recentTattoo: _answers[2],
            recentImmunisation: _answers[3],
          ),
        );
    if (!mounted) return;
    showMessage(
      context,
      result == Eligibility.eligible
          ? 'You can apply to donate. Staff will check again at the camp.'
          : 'You cannot donate right now. You can check again in a week.',
      isError: result != Eligibility.eligible,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final finished = _answers.length == _questions.length;
    return Scaffold(
      appBar: AppBar(title: const Text('Eligibility')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          LinearProgressIndicator(
            value: _answers.length / _questions.length,
            minHeight: 8,
            borderRadius: BorderRadius.circular(8),
            backgroundColor: AppColors.tint,
          ),
          const SizedBox(height: 24),
          if (!finished)
            Text(
              'Question ${_answers.length + 1} of ${_questions.length}',
              style: const TextStyle(color: AppColors.muted),
            ),
          if (finished) ...[
            const _Title('Your answers'),
            for (final (index, question) in _questions.indexed)
              ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(question.text),
                trailing: Text(_answers[index] ? 'Yes' : 'No'),
              ),
            const SizedBox(height: 12),
            const Text(
              'Please check your answers. After you submit them, you cannot '
              'change them or check again for 7 days.',
              style: TextStyle(color: AppColors.muted),
            ),
            const SizedBox(height: 24),
            ActionButton(label: 'Submit', onPressed: _submit),
          ] else ...[
            _Title(_questions[_answers.length].text),
            for (final item in _questions[_answers.length].items)
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  '•  $item',
                  style: const TextStyle(color: AppColors.dark, fontSize: 16),
                ),
              ),
            const SizedBox(height: 32),
            OutlinedButton(
              onPressed: () => setState(() => _answers.add(true)),
              child: const Text('Yes'),
            ),
            const SizedBox(height: 16),
            OutlinedButton(
              onPressed: () => setState(() => _answers.add(false)),
              child: const Text('No'),
            ),
          ],
          if (_answers.isNotEmpty)
            TextButton(
              onPressed: () => setState(_answers.removeLast),
              child: const Text('Previous question'),
            ),
        ],
      ),
    );
  }
}

class _Title extends StatelessWidget {
  const _Title(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text,
          style: const TextStyle(fontSize: 23, fontWeight: FontWeight.bold),
        ),
      );
}
