import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/astro/astro_engine.dart';
import 'package:star_note/core/astro/types.dart';

void main() {
  // P0 target (T0.15): 3000 objects sampled every 10 minutes over a night in
  // under 1 s on a mid-range Android phone. A desktop test machine is several
  // times faster, so it must stay well inside a quarter of that budget.
  test('3000 objects × 72 samples per night stays fast', () {
    final math.Random rnd = math.Random(42);
    const int n = 3000;
    final Float64List ra = Float64List.fromList(
      List<double>.generate(n, (_) => rnd.nextDouble() * 24),
    );
    final Float64List dec = Float64List.fromList(
      List<double>.generate(
        n,
        (_) => math.asin(rnd.nextDouble() * 2 - 1) * 180 / math.pi,
      ),
    );
    const Observer o = Observer(latitudeDeg: 24.14, longitudeDeg: 121.27);
    final DateTime start = DateTime.utc(2026, 12, 21, 9);

    // Warm up (library load, JIT).
    AstroEngine.fixedHorizon(ra, dec, start, o);

    final Stopwatch sw = Stopwatch()..start();
    double checksum = 0;
    for (int i = 0; i < 72; i++) {
      final ({Float64List azimuthDeg, Float64List altitudeDeg}) h =
          AstroEngine.fixedHorizon(
            ra,
            dec,
            start.add(Duration(minutes: 10 * i)),
            o,
          );
      checksum += h.altitudeDeg[i];
    }
    sw.stop();
    // ignore: avoid_print
    print(
      '216,000 positions in ${sw.elapsedMilliseconds} ms '
      '(checksum ${checksum.toStringAsFixed(1)})',
    );
    expect(sw.elapsedMilliseconds, lessThan(250));
  });
}
