import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/medical/medical_policy.dart';
import '../../../core/widgets/action_button.dart';
import '../../../core/widgets/form_fields.dart';
import '../../../core/widgets/messages.dart';
import '../data/camp.dart';
import '../data/camp_repository.dart';

/// Hospital staff record the donor's answers. The donor is accepted,
/// rejected or needs a review; nothing is saved if this page is left early.
class DonorScreeningPage extends StatefulWidget {
  const DonorScreeningPage({
    super.key,
    required this.camp,
    required this.applicant,
  });

  final Camp camp;
  final Applicant applicant;

  @override
  State<DonorScreeningPage> createState() => _DonorScreeningPageState();
}

class _DonorScreeningPageState extends State<DonorScreeningPage> {
  final Map<ScreeningQuestion, bool> _answers = {};
  final _vesAutonomous = TextEditingController();
  final _bdcSource = TextEditingController();
  final _reference = TextEditingController();
  bool _verified = false;

  bool get _complete =>
      _verified && _answers.length == ScreeningQuestion.values.length;

  @override
  void dispose() {
    _vesAutonomous.dispose();
    _bdcSource.dispose();
    _reference.dispose();
    super.dispose();
  }

  Future<ScreeningOutcome> _send({required bool reviewConfirmed}) =>
      context.read<CampRepository>().screen(
            widget.camp,
            widget.applicant,
            answers: _answers,
            vesAutonomous: _vesAutonomous.text,
            bdcSource: _bdcSource.text,
            reference: _reference.text,
            reviewConfirmed: reviewConfirmed,
          );

  Future<void> _submit() async {
    var outcome = await _send(reviewConfirmed: false);
    if (outcome == ScreeningOutcome.needsReview) {
      if (!mounted) return;
      final confirmed = await confirm(
        context,
        title: 'Medical review needed',
        message: 'The donor has diabetes or was vaccinated recently. Has a '
            'medical professional confirmed that they can donate?',
        action: 'Yes, accept',
      );
      if (!confirmed || !mounted) return;
      outcome = await _send(reviewConfirmed: true);
    }
    if (!mounted) return;
    final accepted = outcome == ScreeningOutcome.accepted;
    showMessage(
      context,
      accepted
          ? 'Donation by ${widget.applicant.name} recorded'
          : '${widget.applicant.name} cannot donate. No donation recorded.',
      isError: !accepted,
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: Text(widget.applicant.name)),
        body: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final question in ScreeningQuestion.values)
                _YesNoQuestion(
                  text: question.text,
                  value: _answers[question],
                  onChanged: (value) =>
                      setState(() => _answers[question] = value),
                ),
              TextField(
                controller: _vesAutonomous,
                decoration: const InputDecoration(
                  labelText: 'VES autonomous (optional)',
                ),
              ),
              fieldGap,
              TextField(
                controller: _bdcSource,
                decoration:
                    const InputDecoration(labelText: 'BDC source (optional)'),
              ),
              fieldGap,
              TextField(
                controller: _reference,
                decoration:
                    const InputDecoration(labelText: 'Reference (optional)'),
              ),
              CheckboxListTile(
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                value: _verified,
                onChanged: (value) => setState(() => _verified = value!),
                title: const Text('I checked these answers with the donor'),
              ),
              fieldGap,
              ActionButton(
                label: 'Submit screening',
                onPressed: _complete ? _submit : null,
              ),
            ],
          ),
        ),
      );
}

class _YesNoQuestion extends StatelessWidget {
  const _YesNoQuestion({
    required this.text,
    required this.value,
    required this.onChanged,
  });

  final String text;
  final bool? value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(text, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            SegmentedButton<bool>(
              emptySelectionAllowed: true,
              segments: const [
                ButtonSegment(value: true, label: Text('Yes')),
                ButtonSegment(value: false, label: Text('No')),
              ],
              selected: {if (value != null) value!},
              onSelectionChanged: (selection) {
                if (selection.isNotEmpty) onChanged(selection.first);
              },
            ),
          ],
        ),
      );
}
