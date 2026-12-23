import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/location/geo_location.dart';
import '../../../core/location/location_service.dart';
import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/stream_view.dart';
import '../data/hospital.dart';
import '../data/hospital_repository.dart';

class BloodBanksPage extends StatefulWidget {
  const BloodBanksPage({super.key});

  @override
  State<BloodBanksPage> createState() => _BloodBanksPageState();
}

class _BloodBanksPageState extends State<BloodBanksPage> {
  late final _hospitals = context.read<HospitalRepository>().watchApproved();
  late final _position = context.read<LocationService>().current();
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(title: const Text('Blood banks')),
        body: Column(
          children: [
            SearchField(
              hint: 'Search by name',
              onChanged: (value) => setState(() => _query = value),
            ),
            Expanded(
              child: FutureBuilder<GeoLocation?>(
                future: _position,
                builder: (context, position) => StreamListView<Hospital>(
                  stream: _hospitals,
                  where: (item) => item.name.toLowerCase().contains(_query),
                  emptyMessage: 'No blood banks found.',
                  itemBuilder: (context, item) => InfoCard(
                    title: item.name,
                    lines: [
                      InfoLine(Icons.place, item.address),
                      InfoLine(Icons.mail, item.email),
                      InfoLine(
                        Icons.near_me,
                        distanceLabel(position.data, item.location),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      );
}
