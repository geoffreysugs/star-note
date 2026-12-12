import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/ui/format/sky_format.dart';

void main() {
  const String m = SkyFormat.minus;

  test('right ascension carries rounding into minutes and hours', () {
    expect(SkyFormat.ra(5.588138), '05h 35m 17.3s');
    expect(SkyFormat.ra(0), '00h 00m 00.0s');
    // 23h 59m 59.99s rounds up and wraps to 0h.
    expect(SkyFormat.ra(23 + 59 / 60 + 59.99 / 3600), '00h 00m 00.0s');
    expect(SkyFormat.ra(-1), '23h 00m 00.0s');
  });

  test('declination is signed with degree, prime and double prime', () {
    expect(SkyFormat.dec(22.014444), '+22° 00′ 52″');
    expect(SkyFormat.dec(-5.391111), '${m}05° 23′ 28″');
    expect(SkyFormat.dec(-0.0001), '${m}00° 00′ 00″');
  });

  test('azimuth is zero-padded and wraps at 360', () {
    expect(SkyFormat.azimuth(5), '005.0°');
    expect(SkyFormat.azimuth(359.97), '000.0°');
    expect(SkyFormat.azimuth(-90), '270.0°');
  });

  test('signed values never show a negative zero', () {
    expect(SkyFormat.signedDeg(12.34), '+12.3°');
    expect(SkyFormat.signedDeg(-0.04), '+0.0°');
    expect(SkyFormat.signedDeg(-18.25), '${m}18.3°');
    expect(SkyFormat.signed(-26.71), '${m}26.7');
  });

  test('clock and offset formatting', () {
    final DateTime t = DateTime.utc(2026, 12, 11, 13, 5);
    expect(SkyFormat.clock(t, const Duration(hours: 8)), '21:05');
    expect(SkyFormat.dateClock(t, const Duration(hours: 11)), '12-12 00:05');
    expect(SkyFormat.clock(null, Duration.zero), SkyFormat.none);
    expect(SkyFormat.utcOffset(const Duration(hours: 8)), 'UTC+08:00');
    expect(
      SkyFormat.utcOffset(const Duration(hours: -3, minutes: -30)),
      'UTC${m}03:30',
    );
  });

  test('site coordinates and elevation', () {
    expect(SkyFormat.latitude(25.033), '25.0330° N');
    expect(SkyFormat.latitude(-33.86849), '33.8685° S');
    expect(SkyFormat.latitude(-0.00001), '0.0000° N');
    expect(SkyFormat.longitude(121.565), '121.5650° E');
    expect(SkyFormat.longitude(-155.47), '155.4700° W');
    expect(SkyFormat.elevation(3275.4), '3275 m');
    expect(SkyFormat.elevation(-430), '${m}430 m');
    expect(SkyFormat.elevation(-0.2), '0 m');
  });
}
