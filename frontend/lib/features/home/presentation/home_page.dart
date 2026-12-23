import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/header_panel.dart';
import '../../../core/widgets/menu_tile.dart';
import '../../blood_info/presentation/blood_info_page.dart';
import '../../camps/presentation/open_camps_page.dart';
import '../../donors/data/donor.dart';
import '../../donors/presentation/donor_search_page.dart';
import '../../hospitals/presentation/blood_banks_page.dart';
import '../../requests/presentation/requests_page.dart';
import 'eligibility_banner.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.donor});

  final Donor donor;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('Blood Donor'),
          actions: [
            IconButton(
              tooltip: 'Blood requests',
              icon: const Icon(Icons.notifications),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RequestsPage()),
              ),
            ),
          ],
        ),
        body: ListView(
          children: [
            HeaderPanel(
              title: 'Hello, ${donor.name.split(' ').first}',
              subtitle: 'One donation can save a life',
              trailing: HeaderCircle(child: Text(donor.bloodGroup)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
              child: EligibilityBanner(donor: donor),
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
                  label: 'Nearby donors',
                  hint: 'People who can help',
                  icon: const Image(
                      image: AssetImage('assets/blooddonationlocation.png')),
                  page: DonorSearchPage(savedLocation: donor.location),
                ),
                const MenuTile(
                  label: 'Donation camps',
                  hint: 'Give blood near you',
                  icon:
                      Image(image: AssetImage('assets/blooddonationcamp.png')),
                  page: OpenCampsPage(),
                ),
                const MenuTile(
                  label: 'Blood banks',
                  hint: 'Approved hospitals',
                  icon: Image(image: AssetImage('assets/blood-bank.png')),
                  page: BloodBanksPage(),
                ),
                const MenuTile(
                  label: 'Blood groups',
                  hint: 'Who can give to whom',
                  icon: Image(image: AssetImage('assets/blood-type.png')),
                  page: BloodInfoPage(),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: _QuoteCarousel(),
            ),
          ],
        ),
      );
}

class _QuoteCarousel extends StatelessWidget {
  const _QuoteCarousel();

  static const _slides = [
    (
      image: 'assets/imageforslider2.png',
      text: '"The measure of life is not its DURATION but its DONATION"',
    ),
    (
      image: 'assets/imgforsliderview.png',
      text: '"A bottle of blood saved my life.\nWas it yours?"',
    ),
  ];

  @override
  Widget build(BuildContext context) => Container(
        decoration: BoxDecoration(
          color: AppColors.tint,
          borderRadius: BorderRadius.circular(20),
        ),
        child: CarouselSlider(
          options: CarouselOptions(
            height: 180,
            autoPlay: true,
            viewportFraction: 1,
          ),
          items: [
            for (final slide in _slides)
              Row(
                children: [
                  Expanded(child: Image.asset(slide.image, height: 150)),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Text(
                        slide.text,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      );
}
