import 'package:flutter/material.dart';

import '../../donors/data/donor.dart';
import '../../donors/presentation/donor_search_page.dart';
import '../../profile/presentation/profile_page.dart';
import '../../requests/presentation/create_request_page.dart';
import 'home_page.dart';

/// Bottom navigation for signed-in donors.
class DonorShell extends StatefulWidget {
  const DonorShell({super.key, required this.donor});

  final Donor donor;

  @override
  State<DonorShell> createState() => _DonorShellState();
}

class _DonorShellState extends State<DonorShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) => Scaffold(
        body: switch (_index) {
          0 => HomePage(donor: widget.donor),
          1 => DonorSearchPage(savedLocation: widget.donor.location),
          2 => const CreateRequestPage(),
          _ => ProfilePage(donor: widget.donor),
        },
        bottomNavigationBar: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (index) => setState(() => _index = index),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
            NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
            NavigationDestination(icon: Icon(Icons.add_task), label: 'Request'),
            NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
          ],
        ),
      );
}
