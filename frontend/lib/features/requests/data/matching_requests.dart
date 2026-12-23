import '../../../core/location/geo_location.dart';
import '../../../core/medical/medical_policy.dart';
import '../../donors/data/donor.dart';
import '../../donors/data/donor_repository.dart';
import 'blood_request.dart';

/// The requests [donor] can help with: a suitable blood group, nearby, not
/// their own and not accepted yet. Keeps the order, which is by urgency.
List<BloodRequest> matchingRequests(Donor donor, List<BloodRequest> open) =>
    donor.eligibility == Eligibility.notEligible
        ? const []
        : [
            for (final request in open)
              if (request.requesterId != donor.id &&
                  !request.acceptedBy.contains(donor.id) &&
                  canGiveTo(donor.bloodGroup, request.bloodGroup) &&
                  isNearby(donor.location, request.location))
                request,
          ];

/// Also true when either place is unknown.
bool isNearby(GeoLocation? from, GeoLocation? to) =>
    from == null ||
    to == null ||
    from.distanceKmTo(to) <= DonorRepository.searchRadiusKm;
