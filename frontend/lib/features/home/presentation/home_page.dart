import 'package:carousel_slider/carousel_slider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/header_panel.dart';
import '../../blood_info/presentation/blood_info_page.dart';
import '../../camps/presentation/open_camps_page.dart';
import '../../donors/data/donor.dart';
import '../../donors/presentation/donor_search_page.dart';
import '../../hospitals/presentation/blood_banks_page.dart';
import '../../requests/data/matching_requests.dart';
import '../../requests/presentation/requests_page.dart';
import '../../session/session.dart';
import 'donation_tips.dart';
import 'eligibility_banner.dart';
import 'home_sections.dart';
import 'impact_card.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key, required this.donor});

  final Donor donor;

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(
          title: const Text('RedCount'),
          actions: [
            IconButton(
              tooltip: 'Blood requests',
              icon: _RequestCount(donor: donor),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  EligibilityBanner(donor: donor),
                  const SizedBox(height: 12),
                  const _Shortcuts(),
                  const SizedBox(height: 12),
                  const _QuoteCarousel(),
                  const SizedBox(height: 12),
                  ImpactCard(donor: donor),
                  const MyRequestSection(),
                  PatientsSection(donor: donor),
                  NextCampSection(donor: donor),
                ],
              ),
            ),
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  SectionTitle('Good to know'),
                  DonationTips(),
                ],
              ),
            ),
          ],
        ),
      );
}

class _Shortcuts extends StatelessWidget {
  const _Shortcuts();

  static const _items = [
    ('Nearby donors', 'assets/blooddonationlocation.png', DonorSearchPage()),
    ('Donation camps', 'assets/blooddonationcamp.png', OpenCampsPage()),
    ('Blood banks', 'assets/blood-bank.png', BloodBanksPage()),
    ('Blood groups', 'assets/blood-type.png', BloodInfoPage()),
  ];

  @override
  Widget build(BuildContext context) => Card(
        margin: EdgeInsets.zero,
        clipBehavior: Clip.antiAlias,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (label, image, page) in _items)
              Expanded(
                child: InkWell(
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => page),
                  ),
                  child: Padding(
                    padding:
                        const EdgeInsets.symmetric(vertical: 14, horizontal: 4),
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: AppColors.tint,
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: Image.asset(image),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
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

/// Bell with the number of patients this donor can help.
class _RequestCount extends StatelessWidget {
  const _RequestCount({required this.donor});

  final Donor donor;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: context.read<Session>().openRequests,
        builder: (context, requests, _) {
          final count = matchingRequests(donor, requests.data ?? []).length;
          return Badge(
            isLabelVisible: count > 0,
            label: Text('$count'),
            backgroundColor: Colors.white,
            textColor: AppColors.primary,
            child: const Icon(Icons.notifications),
          );
        },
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
