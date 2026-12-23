import '../../camps/data/camp.dart';
import '../../requests/data/blood_request.dart';

/// The donor's confirmed donations, at camps and to requests.
class DonationHistory {
  const DonationHistory({required this.count, required this.last});

  factory DonationHistory.of(
    List<CampApplication> applications,
    List<RequestResponse> responses,
  ) {
    final dates = [
      for (final item in applications)
        if (item.status == ApplicantStatus.accepted) item.donatedAt,
      for (final item in responses)
        if (item.hasDonated) item.donatedAt,
    ];
    final known = dates.nonNulls.toList()..sort();
    return DonationHistory(count: dates.length, last: known.lastOrNull);
  }

  final int count;
  final DateTime? last;
}
