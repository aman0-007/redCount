import 'package:blood_donor/core/location/geo_location.dart';
import 'package:blood_donor/core/utils/dates.dart';
import 'package:blood_donor/core/utils/validators.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('distance between Mumbai and Pune is about 120 km', () {
    const mumbai = GeoLocation(19.0760, 72.8777);
    const pune = GeoLocation(18.5204, 73.8567);
    expect(mumbai.distanceKmTo(pune), closeTo(120, 2));
    expect(distanceLabel(mumbai, null), isNull);
  });

  test('dates are sent as YYYY-MM-DD and shown as dd/MM/yyyy', () {
    expect(toIsoDate(DateTime(2001, 3, 5)), '2001-03-05');
    expect(formatIsoDate('2001-03-05'), '05/03/2001');
  });

  test('validators', () {
    expect(validateNewEmail('a@gmail.com'), isNull);
    expect(validateNewEmail('a@example.com'), isNotNull);
    expect(validatePhone('+91 98765 43210'), isNull);
    expect(validatePhone('12'), isNotNull);
    expect(validateNewPassword('Abcdef1!'), isNull);
    expect(validateNewPassword('abcdefgh'), isNotNull);
    expect(requiredText('  '), isNotNull);
  });
}
