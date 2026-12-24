import '../../core/location/geo_location.dart';
import '../../core/location/location_service.dart';
import '../../core/state/shared_value.dart';
import '../admin/data/admin_repository.dart';
import '../auth/data/auth_repository.dart';
import '../camps/data/camp.dart';
import '../camps/data/camp_repository.dart';
import '../donors/data/donation_history.dart';
import '../donors/data/donor.dart';
import '../donors/data/donor_repository.dart';
import '../hospitals/data/hospital.dart';
import '../hospitals/data/hospital_repository.dart';
import '../requests/data/blood_request.dart';
import '../requests/data/request_repository.dart';

/// Null when neither the phone's position nor a saved one is known.
typedef NearbyDonors = ({GeoLocation center, List<DonorListing> donors})?;

/// The app's shared state: everything the signed-in user's screens show.
///
/// Screens read from here instead of from the repositories, so opening one
/// again costs nothing. Changes are still made through the repositories, and
/// arrive here by themselves. All of it is forgotten when the user changes.
class Session {
  Session({
    required AuthRepository auth,
    required DonorRepository donors,
    required HospitalRepository hospitals,
    required CampRepository camps,
    required RequestRepository requests,
    required LocationService location,
    required AdminRepository admin,
  }) : _donors = donors,
       _requests = requests,
       _admin = admin,
       userId = SharedValue.live(() => auth.userIds) {
    String uid() => auth.userId;
    isAdmin = _add(SharedValue.live(() => admin.watchIsAdmin(uid())));
    donor = _add(SharedValue.live(() => donors.watch(uid())));
    hospital = _add(SharedValue.live(() => hospitals.watch(uid())));

    openRequests = _add(
      SharedValue.live(() async* {
        // The saved place first, because it needs no permission.
        final near =
            _movedTo ?? donor.value.data?.location ?? await position.get();
        yield* requests.watchOpen(near: near);
      }),
    );
    myRequests = _add(SharedValue.live(() => requests.watchMine(uid())));
    responses = _add(SharedValue.live(() => requests.watchResponses(uid())));
    openCamps = _add(SharedValue.live(camps.watchOpen));
    applications = _add(SharedValue.live(() => camps.watchApplications(uid())));
    bloodBanks = _add(SharedValue.live(hospitals.watchApproved));
    position = _add(
      SharedValue.cached(
        location.current,
        maxAge: const Duration(minutes: 10),
        keep: (position) => position != null,
      ),
    );

    hospitalCamps = _add(SharedValue.live(() => camps.watchForHospital(uid())));

    allHospitals = _add(SharedValue.live(admin.watchHospitals));
    donorCount = _add(SharedValue.cached(admin.countDonors, maxAge: _maxAge));
    reports = _add(SharedValue.cached(admin.loadReports, maxAge: _maxAge));
    blockedUsers = _add(
      SharedValue.cached(admin.loadBlockedUsers, maxAge: _maxAge),
    );
    allDonors = _add(SharedValue.cached(admin.loadDonors, maxAge: _maxAge));

    userId.addListener(_onUserChanged);
  }

  static const _maxAge = Duration(minutes: 10);

  final DonorRepository _donors;
  final RequestRepository _requests;
  final AdminRepository _admin;
  final List<SharedValue<Object?>> _all = [];
  final Map<String, SharedValue<Object?>> _byKey = {};
  String? _currentUser;

  /// A new saved location that [donor] may not show yet.
  GeoLocation? _movedTo;
  bool _userKnown = false;

  // ---------- Account ----------

  /// Null when signed out.
  final SharedValue<String?> userId;
  late final SharedValue<bool> isAdmin;
  late final SharedValue<Donor?> donor;
  late final SharedValue<Hospital?> hospital;

  // ---------- Donors ----------

  late final SharedValue<List<BloodRequest>> openRequests;
  late final SharedValue<List<BloodRequest>> myRequests;
  late final SharedValue<List<RequestResponse>> responses;
  late final SharedValue<List<Camp>> openCamps;
  late final SharedValue<List<CampApplication>> applications;
  late final SharedValue<List<Hospital>> bloodBanks;

  /// The phone's position. May ask the user for permission.
  late final SharedValue<GeoLocation?> position;

  /// Null while loading. Depends on [applications] and [responses].
  DonationHistory? get donations {
    final camps = applications.value.data;
    final requests = responses.value.data;
    return camps == null || requests == null
        ? null
        : DonationHistory.of(camps, requests);
  }

  /// Donors of one blood group near the user, or of all groups.
  SharedValue<NearbyDonors> nearbyDonors(String? bloodGroup) => _keyed(
    'nearby/$bloodGroup',
    () => SharedValue.cached(
      () async {
        final center = await position.get() ?? donor.value.data?.location;
        if (center == null) return null;
        return (
          center: center,
          donors: await _donors.search(center, bloodGroup: bloodGroup),
        );
      },
      maxAge: _maxAge,
      keep: (result) => result != null,
    ),
  );

  /// For when the user's saved location has changed.
  void onLocationChanged(GeoLocation location) {
    _movedTo = location;
    openRequests.refresh();
    for (final MapEntry(:key, :value) in _byKey.entries) {
      if (key.startsWith('nearby/')) value.reset();
    }
  }

  /// The patient of the user's own request, or of one they accepted. Never
  /// changes, so it is loaded once.
  SharedValue<PatientDetails> patientOf(String requestId) => _keyed(
    'patient/$requestId',
    () => SharedValue.cached(
      () => _requests.patient(requestId),
      maxAge: const Duration(days: 1),
    ),
  );

  // ---------- Hospitals ----------

  late final SharedValue<List<Camp>> hospitalCamps;

  // ---------- Admins ----------

  late final SharedValue<List<Hospital>> allHospitals;
  late final SharedValue<int> donorCount;
  late final SharedValue<List<DonorRecord>> allDonors;
  late final SharedValue<List<ReportedRequest>> reports;
  late final SharedValue<List<BlockedUser>> blockedUsers;

  SharedValue<List<CampSummary>> campsOf(String hospitalId) => _keyed(
    'camps/$hospitalId',
    () =>
        SharedValue.cached(() => _admin.loadCamps(hospitalId), maxAge: _maxAge),
  );

  SharedValue<List<Applicant>> donorsOf(Camp camp) => _keyed(
    'donors/${camp.path}',
    () =>
        SharedValue.cached(() => _admin.loadCampDonors(camp), maxAge: _maxAge),
  );

  void dispose() {
    userId.dispose();
    for (final value in [..._all, ..._byKey.values]) {
      value.dispose();
    }
  }

  SharedValue<T> _add<T>(SharedValue<T> value) {
    _all.add(value);
    return value;
  }

  SharedValue<T> _keyed<T>(String key, SharedValue<T> Function() create) =>
      _byKey.putIfAbsent(key, create) as SharedValue<T>;

  void _onUserChanged() {
    final user = userId.value.data;
    final changed = _userKnown && user != _currentUser;
    _userKnown = true;
    _currentUser = user;
    if (!changed) return;
    _movedTo = null;
    for (final value in [..._all, ..._byKey.values]) {
      value.reset();
    }
  }
}
