import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/info_card.dart';
import '../../../core/widgets/search_field.dart';
import '../../../core/widgets/places_view.dart';
import '../../session/session.dart';
import '../data/hospital.dart';

class BloodBanksPage extends StatefulWidget {
  const BloodBanksPage({super.key});

  @override
  State<BloodBanksPage> createState() => _BloodBanksPageState();
}

class _BloodBanksPageState extends State<BloodBanksPage> {
  bool _showMap = false;
  String _query = '';

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Blood banks'),
          actions: [
            MapSwitch(
              showMap: _showMap,
              onChanged: (value) => setState(() => _showMap = value),
            ),
          ],
        ),
        body: Column(
          children: [
            SearchField(
              hint: 'Search by name',
              onChanged: (value) => setState(() => _query = value),
            ),
            Expanded(
              child: PlacesView<Hospital>(
                showMap: _showMap,
                places: context.read<Session>().bloodBanks,
                idOf: (item) => item.id,
                locationOf: (item) => item.location,
                icon: Icons.local_hospital,
                where: (item) => item.name.toLowerCase().contains(_query),
                emptyMessage: 'No blood banks found.',
                cardBuilder: (context, item, distance) => InfoCard(
                  title: item.name,
                  lines: [
                    InfoLine(Icons.place, item.address),
                    InfoLine(Icons.mail, item.email),
                    InfoLine(Icons.near_me, distance),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
}
