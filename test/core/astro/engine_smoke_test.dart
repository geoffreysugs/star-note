import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/types.dart';

void main() {
  test('native library loads and reports the expected version', () {
    expect(AstroEngine.nativeVersion, AstroEngine.expectedNativeVersion);
  });

  test('ut conversion round-trips and J2000 is day zero', () {
    final DateTime j2000 = DateTime.utc(2000, 1, 1, 12);
    expect(utFromDateTime(j2000), 0);
    final DateTime t = DateTime.utc(2026, 12, 11, 3, 4, 5);
    expect(dateTimeFromUt(utFromDateTime(t)), t);
  });

  test(
    'Sun is high at local noon in Taipei in June, below horizon at night',
    () {
      const Observer taipei = Observer(
        latitudeDeg: 25.033,
        longitudeDeg: 121.565,
      );
      final BodyPosition noon = AstroEngine.position(
        Body.sun,
        DateTime.utc(2026, 6, 21, 4), // 12:00 local (UTC+8)
        taipei,
      );
      expect(noon.horizontal.altitudeDeg, greaterThan(80));
      final BodyPosition night = AstroEngine.position(
        Body.sun,
        DateTime.utc(2026, 6, 21, 16), // midnight local
        taipei,
      );
      expect(night.horizontal.altitudeDeg, lessThan(-30));
    },
  );
}
