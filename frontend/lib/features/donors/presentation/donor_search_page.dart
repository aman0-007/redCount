import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/location/location_service.dart';
import '../../../core/utils/blood_groups.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/stream_view.dart';
import '../data/donor.dart';
import '../data/donor_repository.dart';

typedef _Results = ({GeoLocation center, List<DonorListing> donors});

class DonorSearchPage extends StatefulWidget {
  const DonorSearchPage({super.key, required this.savedLocation});

  /// Used when the device's own position is unavailable.
  final GeoLocation? savedLocation;

  @override
  State<DonorSearchPage> createState() => _DonorSearchPageState();
}

class _DonorSearchPageState extends State<DonorSearchPage> {
  late final Future<GeoLocation?> _center = context
      .read<LocationService>()
      .current()
      .then((position) => position ?? widget.savedLocation);
  late Future<_Results?> _results = _search();
  String? _bloodGroup;

  Future<_Results?> _search() async {
    final repository = context.read<DonorRepository>();
    final bloodGroup = _bloodGroup;
    final center = await _center;
    if (center == null) return null;
    final donors = await repository.search(center, bloodGroup: bloodGroup);
    return (center: center, donors: donors);
  }

  void _select(String? bloodGroup) => setState(() {
        _bloodGroup = bloodGroup;
        _results = _search();
      });

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Find donors')),
        body: Column(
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
              padding: EdgeInsets.all(16),
              child: Text(
                'To contact donors, post a blood request. Donors who accept '
                'share their phone number with you.',
              ),
            ),
            Expanded(
              child: FutureBuilder<_Results?>(
                future: _results,
                builder: (context, snapshot) {
                  if (snapshot.connectionState != ConnectionState.done) {
                    return const Center(child: CircularProgressIndicator());
                  }
                  if (snapshot.hasError) {
                    debugPrint('Donor search failed: ${snapshot.error}');
                    return const CenteredMessage(
                      'Could not load. Please try again.',
                    );
                  }
                  final results = snapshot.data;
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
                  return ListView.builder(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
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
                  );
                },
              ),
            ),
          ],
        ),
      );
}
