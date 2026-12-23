import 'dart:async';

import 'package:blood_donor/features/session/session.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fakes.dart';

class _SwitchingAuth extends FakeAuth {
  final users = StreamController<String?>();

  @override
  Stream<String?> get userIds => users.stream;
}

void main() {
  test("the next user never sees the previous user's data", () async {
    final auth = _SwitchingAuth();
    final session = Session(
      auth: auth,
      donors: FakeDonors(profile: donor()),
      hospitals: FakeHospitals(),
      camps: FakeCamps(),
      requests: FakeRequests(),
      location: FakeLocation(),
      admin: FakeAdmin(),
    );
    auth.users.add('me');
    await pumpEventQueue();
    final nearby = session.nearbyDonors(null);
    expect((await session.donor.get())?.name, 'Asha');
    expect((await nearby.get())!.donors, isNotEmpty);

    auth.users.add('me');
    await pumpEventQueue();
    expect(session.donor.value.hasData, isTrue);

    auth.users.add(null);
    await pumpEventQueue();
    expect(session.donor.value.hasData, isFalse);
    expect(nearby.value.hasData, isFalse);
    session.dispose();
  });
}
