import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/skeleton_list.dart';
import '../../../core/location/location_prompt.dart';
import '../../../core/location/geo_location.dart';
import '../../../core/utils/blood_groups.dart';
import '../../../core/widgets/centered_message.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/shared_view.dart';
import '../../session/session.dart';
import '../data/donor_repository.dart';

class DonorSearchPage extends StatefulWidget {
  const DonorSearchPage({super.key});

  @override
  State<DonorSearchPage> createState() => _DonorSearchPageState();
}

class _DonorSearchPageState extends State<DonorSearchPage> {
  String? _bloodGroup;

  void _select(String? bloodGroup) => setState(() => _bloodGroup = bloodGroup);

  /// Also asks for the position again, in case the user has moved.
  Future<void> _refresh() async {
    final session = context.read<Session>();
    await session.recheckLocation();
    await session.nearbyDonors(_bloodGroup).refresh();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: const Text('Find donors'),
      actions: [RefreshButton(onRefresh: _refresh)],
    ),
    body: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
          child: Wrap(
            spacing: 8,
            runSpacing: 4,
            children: [
              ChoiceChip(
                label: const Text('All'),
                selected: _bloodGroup == null,
                onSelected: (_) => _select(null),
              ),
              for (final group in bloodGroups)
                ChoiceChip(
                  label: Text(group),
                  selected: _bloodGroup == group,
                  onSelected: (_) => _select(group),
                ),
            ],
          ),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(16, 12, 16, 4),
          child: Text(
            'To contact donors, post a blood request. Donors who accept '
            'share their phone number with you.',
          ),
        ),
        const LocationBanner(),
        Expanded(
          child: SharedView<NearbyDonors>(
            // A new key, because each blood group has its own results.
            key: ValueKey(_bloodGroup),
            value: context.read<Session>().nearbyDonors(_bloodGroup),
            loading: const SkeletonList(),
            builder: (context, results) {
              if (results == null) {
                return const CenteredMessage(
                  'Turn on location, or add one to your profile, to find '
                  'donors near you.',
                );
              }
              if (results.donors.isEmpty) {
                return CenteredMessage(
                  'No donors found within '
                  '${DonorRepository.searchRadiusKm.round()} km.',
                );
              }
              return RefreshIndicator(
                onRefresh: _refresh,
                child: ListView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(16),
                  itemCount: results.donors.length,
                  itemBuilder: (context, index) {
                    final donor = results.donors[index];
                    return InfoCard(
                      title: donor.name,
                      badge: donor.bloodGroup,
                      lines: [
                        InfoLine(
                          Icons.near_me,
                          distanceLabel(results.center, donor.location),
                        ),
                      ],
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    ),
  );
}
