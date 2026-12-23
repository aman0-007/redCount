import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';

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
          leading: Padding(
            padding: const EdgeInsets.all(14),
            child: Image.asset('assets/blooddrop.png'),
          ),
          title: const Text('Blood Donor'),
          actions: [
            IconButton(
              tooltip: 'Blood requests',
              icon: Image.asset('assets/nonotification.png', width: 24),
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const RequestsPage()),
              ),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            const _QuoteCarousel(),
            const SizedBox(height: 24),
            EligibilityBanner(eligibility: donor.eligibility),
            const SizedBox(height: 24),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              mainAxisSpacing: 16,
              crossAxisSpacing: 16,
              childAspectRatio: 1.2,
              children: [
                MenuTile(
                  label: 'Nearby donors',
                  image: 'assets/blooddonationlocation.png',
                  page: DonorSearchPage(savedLocation: donor.location),
                ),
                const MenuTile(
                  label: 'Donation camps',
                  image: 'assets/blooddonationcamp.png',
                  page: OpenCampsPage(),
                ),
                const MenuTile(
                  label: 'Blood banks',
                  image: 'assets/blood-bank.png',
                  page: BloodBanksPage(),
                ),
                const MenuTile(
                  label: 'Blood groups',
                  image: 'assets/blood-type.png',
                  page: BloodInfoPage(),
                ),
              ],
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
          color: const Color(0xFFF5EFED),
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
