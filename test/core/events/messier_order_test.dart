import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/night.dart';
import 'package:star_note/core/astro/types.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/events/messier_order.dart';
import 'package:star_note/core/geo/horizon_profile.dart';

const Observer _taipei = Observer(latitudeDeg: 25.033, longitudeDeg: 121.565);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final List<MessierTarget> targets = <MessierTarget>[];

  setUpAll(() async {
    final CatalogDatabase db = await CatalogDatabase.openAsset();
    for (int n = 1; n <= 110; n++) {
      final DsoRow row = (await db.messierObject(n))!;
      targets.add((number: n, raHours: row.ra / 15, decDeg: row.dec));
    }
    await db.close();
  });

  // 2027-03-08 is a new Moon in the marathon season.
  NightWindow night(Observer at) =>
      NightWindow.compute(at, DateTime.utc(2027, 3, 8, 4));

  test('a marathon night at Taipei starts in the west and ends at M30', () {
    final Stopwatch watch = Stopwatch()..start();
    final MessierOrder order = MessierOrder.compute(
      _taipei,
      night(_taipei),
      targets,
    );
    expect(watch.elapsed, lessThan(const Duration(seconds: 3)));

    expect(
      order.entries.map((MessierOrderEntry e) => e.number).toSet().length,
      110,
    );
    expect(order.visibleCount, greaterThanOrEqualTo(105));
    final List<MessierOrderEntry> seen = order.entries
        .take(order.visibleCount)
        .toList();
    final List<int> numbers = <int>[
      for (final MessierOrderEntry e in seen) e.number,
    ];
    // The two galaxies of the western evening sky go first.
    expect(numbers.take(8), containsAll(<int>[74, 77]));
    // The eastern dawn objects come last.
    expect(numbers.skip(numbers.length - 8), containsAll(<int>[72, 73]));
    final int m30 = numbers.indexOf(30);
    expect(m30 == -1 || m30 >= numbers.length - 3, isTrue);
    for (int i = 0; i < seen.length; i++) {
      final MessierOrderEntry e = seen[i];
      expect(e.suggestedUtc!.isBefore(e.fromUtc!), isFalse);
      expect(
        e.suggestedUtc!.difference(e.untilUtc!),
        lessThan(MessierOrder.sampleStep),
      );
      if (i > 0) {
        expect(e.suggestedUtc!.isBefore(seen[i - 1].suggestedUtc!), isFalse);
      }
    }
  });

  test('suggested times agree with the engine altitude and twilight', () {
    final MessierOrder order = MessierOrder.compute(
      _taipei,
      night(_taipei),
      targets,
    );
    for (final MessierOrderEntry e in order.entries) {
      if (!e.isVisible) {
        continue;
      }
      final double sun = AstroEngine.position(
        Body.sun,
        e.fromUtc!,
        _taipei,
        refraction: false,
      ).horizontal.altitudeDeg;
      expect(
        sun,
        lessThanOrEqualTo(e.visibility == MessierVisibility.dark ? -12 : -9),
      );
    }
    expect(order.darkStartUtc, night(_taipei).nauticalDusk);
  });

  test('marks the far northern objects as out of reach from Sydney', () {
    const Observer sydney = Observer(
      latitudeDeg: -33.868,
      longitudeDeg: 151.209,
    );
    final MessierOrder order = MessierOrder.compute(
      sydney,
      NightWindow.compute(sydney, DateTime.utc(2027, 3, 8, 1)),
      targets,
    );
    final Set<int> never = <int>{
      for (final MessierOrderEntry e in order.entries)
        if (e.visibility == MessierVisibility.latitude) e.number,
    };
    expect(never, containsAll(<int>[81, 82, 52, 103]));
    expect(never, isNot(contains(42)));
  });

  test('a high horizon takes objects away', () {
    final MessierOrder open = MessierOrder.compute(
      _taipei,
      night(_taipei),
      targets,
    );
    final MessierOrder walled = MessierOrder.compute(
      _taipei,
      night(_taipei),
      targets,
      horizon: HorizonProfile.uniform(30),
    );
    expect(walled.visibleCount, lessThan(open.visibleCount));
  });

  test('a white night has nothing to offer', () {
    const Observer north = Observer(latitudeDeg: 65, longitudeDeg: 25);
    final MessierOrder order = MessierOrder.compute(
      north,
      NightWindow.compute(north, DateTime.utc(2027, 6, 21, 10)),
      targets,
    );
    expect(order.visibleCount, 0);
    expect(order.darkStartUtc, isNull);
    expect(order.entries, hasLength(110));
  });
}
