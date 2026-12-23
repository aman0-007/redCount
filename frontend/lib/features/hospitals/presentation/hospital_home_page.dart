import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/widgets/header_panel.dart';
import '../../../core/widgets/menu_tile.dart';
import '../../auth/data/auth_repository.dart';
import '../../camps/presentation/create_camp_page.dart';
import '../../camps/presentation/hospital_camps_page.dart';
import '../data/hospital.dart';

class HospitalHomePage extends StatelessWidget {
  const HospitalHomePage({super.key, required this.hospital});

  final Hospital hospital;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Hospital'),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: context.read<AuthRepository>().signOut,
            ),
          ],
        ),
        body: ListView(
          children: [
            HeaderPanel(
              title: hospital.name,
              subtitle: hospital.address,
              trailing: const HeaderCircle(
                child: Icon(Icons.local_hospital, size: 32),
              ),
            ),
            GridView.extent(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.all(16),
              maxCrossAxisExtent: 260,
              mainAxisSpacing: 12,
              crossAxisSpacing: 12,
              childAspectRatio: 1.1,
              children: [
                MenuTile(
                  label: 'New camp',
                  hint: 'Plan a donation camp',
                  icon: const Icon(Icons.add_circle),
                  page: CreateCampPage(hospital: hospital),
                ),
                MenuTile(
                  label: 'Open camps',
                  hint: 'Screen donors',
                  icon: const Icon(Icons.groups),
                  page: HospitalCampsPage.open(hospitalId: hospital.id),
                ),
                MenuTile(
                  label: 'Records',
                  hint: 'Past donations',
                  icon: const Icon(Icons.fact_check),
                  page: HospitalCampsPage.records(hospitalId: hospital.id),
                ),
              ],
            ),
          ],
        ),
      );
}
