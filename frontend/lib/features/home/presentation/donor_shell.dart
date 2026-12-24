import 'package:material_ui/material_ui.dart';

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

  /// Pages are built when first opened, and then keep what the user typed.
  final Set<int> _opened = {0};

  void _open(int index) => setState(() {
    _index = index;
    _opened.add(index);
  });

  Widget _page(int index) => switch (index) {
    0 => HomePage(donor: widget.donor),
    1 => const DonorSearchPage(),
    2 => const CreateRequestPage(),
    _ => ProfilePage(donor: widget.donor),
  };

  @override
  Widget build(BuildContext context) => PopScope(
    // Back leads to the home tab before it closes the app.
    canPop: _index == 0,
    onPopInvokedWithResult: (didPop, _) {
      if (!didPop) _open(0);
    },
    child: Scaffold(
      body: IndexedStack(
        index: _index,
        children: [
          for (var index = 0; index < 4; index++)
            // Hidden pages do not animate, which saves work.
            TickerMode(
              enabled: index == _index,
              child: _opened.contains(index) ? _page(index) : const SizedBox(),
            ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: _open,
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.search), label: 'Search'),
          NavigationDestination(icon: Icon(Icons.add_task), label: 'Request'),
          NavigationDestination(icon: Icon(Icons.person), label: 'Profile'),
        ],
      ),
    ),
  );
}
