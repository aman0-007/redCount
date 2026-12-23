import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
          title: Text(hospital.name),
          actions: [
            IconButton(
              tooltip: 'Sign out',
              icon: const Icon(Icons.logout),
              onPressed: context.read<AuthRepository>().signOut,
            ),
          ],
        ),
        body: GridView.count(
          padding: const EdgeInsets.all(16),
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            MenuTile(
              label: 'New camp',
              image: 'assets/blooddonationcamp.png',
              page: CreateCampPage(hospital: hospital),
            ),
            MenuTile(
              label: 'Open camps',
              image: 'assets/blooddonationlocation.png',
              page: HospitalCampsPage.open(hospitalId: hospital.id),
            ),
            MenuTile(
              label: 'Records',
              image: 'assets/blood-type.png',
              page: HospitalCampsPage.records(hospitalId: hospital.id),
            ),
          ],
        ),
      );
}
