import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/data/catalog_database.dart';
import 'package:star_note/core/starhop/starhop.dart';

void main() {
  group('StarHopGeometry', () {
    test('angularSeparationDeg handles RA 0/360 wraparound accurately', () {
      final double sep = StarHopGeometry.angularSeparationDeg(
        359.0,
        0.0,
        1.0,
        0.0,
      );
      expect(sep, closeTo(2.0, 1e-9));
    });

    test('angularSeparationDeg is accurate near celestial poles', () {
      // Two points at Dec +89° separated by 180° in RA are 2° apart across
      // the North Celestial Pole.
      final double sep = StarHopGeometry.angularSeparationDeg(
        10.0,
        89.0,
        190.0,
        89.0,
      );
      expect(sep, closeTo(2.0, 1e-6));
    });

    test('positionAngleDeg returns N=0, E=90, S=180, W=270', () {
      expect(
        StarHopGeometry.positionAngleDeg(10.0, 0.0, 10.0, 5.0),
        closeTo(0.0, 1e-6),
      );
      expect(
        StarHopGeometry.positionAngleDeg(10.0, 0.0, 15.0, 0.0),
        closeTo(90.0, 1e-6),
      );
      expect(
        StarHopGeometry.positionAngleDeg(10.0, 0.0, 10.0, -5.0),
        closeTo(180.0, 1e-6),
      );
      expect(
        StarHopGeometry.positionAngleDeg(10.0, 0.0, 5.0, 0.0),
        closeTo(270.0, 1e-6),
      );
      // Crossing RA=0° eastward from 359° to 1° -> PA 90° (East).
      expect(
        StarHopGeometry.positionAngleDeg(359.0, 0.0, 1.0, 0.0),
        closeTo(90.0, 1e-6),
      );
    });

    test('SkyCardinal maps 8 sectors cleanly around 0/360', () {
      expect(SkyCardinal.fromPositionAngleDeg(0), SkyCardinal.north);
      expect(SkyCardinal.fromPositionAngleDeg(350), SkyCardinal.north);
      expect(SkyCardinal.fromPositionAngleDeg(45), SkyCardinal.northEast);
      expect(SkyCardinal.fromPositionAngleDeg(90), SkyCardinal.east);
      expect(SkyCardinal.fromPositionAngleDeg(135), SkyCardinal.southEast);
      expect(SkyCardinal.fromPositionAngleDeg(180), SkyCardinal.south);
      expect(SkyCardinal.fromPositionAngleDeg(225), SkyCardinal.southWest);
      expect(SkyCardinal.fromPositionAngleDeg(270), SkyCardinal.west);
      expect(SkyCardinal.fromPositionAngleDeg(315), SkyCardinal.northWest);
    });

    test('sphericalCentroid averages cleanly across RA 0/360 boundary', () {
      final ({double raDeg, double decDeg}) c =
          StarHopGeometry.sphericalCentroid(
            const <({double raDeg, double decDeg})>[
              (raDeg: 358.0, decDeg: 10.0),
              (raDeg: 2.0, decDeg: 10.0),
            ],
          );
      // Should be near 0° (or 360°), not 180°!
      final double raDistFromZero = c.raDeg > 180 ? 360 - c.raDeg : c.raDeg;
      expect(raDistFromZero, lessThan(0.01));
      expect(c.decDeg, closeTo(10.0, 0.05));
    });
  });

  group('StarHopPlanner (synthetic)', () {
    test('returns null on empty catalog or only coincident star', () {
      expect(
        StarHopPlanner.plan(
          targetLabel: 'Test',
          targetRaDeg: 10.0,
          targetDecDeg: 20.0,
          catalogStars: const <HopStar>[],
        ),
        isNull,
      );
      expect(
        StarHopPlanner.plan(
          targetLabel: 'Same',
          targetRaDeg: 10.0,
          targetDecDeg: 20.0,
          catalogStars: const <HopStar>[
            HopStar(id: 1, raDeg: 10.0, decDeg: 20.0, mag: 1.0, name: 'Self'),
          ],
        ),
        isNull,
      );
    });

    test('prefers bright stepping-stone chain over huge direct jump', () {
      const List<HopStar> stars = <HopStar>[
        // Bright anchor 8° west of target
        HopStar(
          id: 1,
          raDeg: 10.0,
          decDeg: 0.0,
          mag: 2.0,
          name: 'Anchor',
          bayer: 'Alp',
          constellation: 'And',
        ),
        // Bright guide star halfway (4° from anchor, 4° from target)
        HopStar(
          id: 2,
          raDeg: 14.0,
          decDeg: 0.0,
          mag: 3.8,
          name: 'MidBright',
          bayer: 'Bet',
          constellation: 'And',
        ),
        // Faint guide star also halfway
        HopStar(id: 3, raDeg: 14.0, decDeg: 0.5, mag: 6.0),
      ];

      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'Target',
        targetRaDeg: 18.0,
        targetDecDeg: 0.0,
        catalogStars: stars,
      );

      expect(route, isNotNull);
      expect(route!.anchor.id, 1);
      expect(route.anchorRelaxed, isFalse);
      expect(route.legs, hasLength(2));
      expect(route.legs[0].from.star?.id, 1);
      expect(route.legs[0].to.star?.id, 2);
      expect(route.legs[0].distanceDeg, closeTo(4.0, 0.05));
      expect(route.legs[0].cardinal, SkyCardinal.east);
      expect(route.legs[1].from.star?.id, 2);
      expect(route.legs[1].to.isTarget, isTrue);
      expect(route.legs[1].distanceDeg, closeTo(4.0, 0.05));
      expect(route.totalDistanceDeg, closeTo(8.0, 0.1));
    });

    test(
      'relaxes anchor magnitude in sparse region and flags anchorRelaxed',
      () {
        const List<HopStar> sparse = <HopStar>[
          HopStar(id: 10, raDeg: 100.0, decDeg: 50.0, mag: 4.8, name: 'Faint'),
        ];

        final StarHopRoute? route = StarHopPlanner.plan(
          targetLabel: 'SparseObj',
          targetRaDeg: 103.0,
          targetDecDeg: 50.0,
          catalogStars: sparse,
        );

        expect(route, isNotNull);
        expect(route!.anchorRelaxed, isTrue);
        expect(route.anchorRelaxedForAltitude, isFalse);
        expect(route.anchor.id, 10);
        expect(route.legs, hasLength(1));
      },
    );

    test('keeps anchorRelaxedForAltitude false in sparse region even with altitude filter', () {
      const List<HopStar> sparse = <HopStar>[
        HopStar(id: 10, raDeg: 100.0, decDeg: 50.0, mag: 4.8, name: 'Faint'),
      ];

      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'SparseObj',
        targetRaDeg: 103.0,
        targetDecDeg: 50.0,
        catalogStars: sparse,
        altitudeDegOf: (HopStar _) => 45.0,
      );

      expect(route, isNotNull);
      expect(route!.anchorRelaxed, isTrue);
      expect(route.anchorRelaxedForAltitude, isFalse);
      expect(route.anchorLow, isFalse);
    });

    test('handles RA 0/360 wraparound seamlessly in multi-hop route', () {
      const List<HopStar> stars = <HopStar>[
        HopStar(id: 1, raDeg: 357.0, decDeg: 0.0, mag: 2.1, name: 'WestStar'),
        HopStar(id: 2, raDeg: 359.5, decDeg: 0.0, mag: 3.9, name: 'ZeroStar'),
      ];

      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'WrapTarget',
        targetRaDeg: 2.0,
        targetDecDeg: 0.0,
        catalogStars: stars,
        config: const StarHopConfig(finderFovDeg: 3.0),
      );

      expect(route, isNotNull);
      expect(route!.legs, hasLength(2));
      expect(route.legs[0].cardinal, SkyCardinal.east);
      expect(route.legs[1].cardinal, SkyCardinal.east);
      expect(route.totalDistanceDeg, closeTo(5.0, 0.05));
    });

    test('excludes low-altitude bright anchor in favor of higher star', () {
      const List<HopStar> stars = <HopStar>[
        HopStar(
          id: 1,
          raDeg: 10.0,
          decDeg: -50.0,
          mag: 0.5,
          name: 'LowBright',
          bayer: 'Alp',
          constellation: 'Cen',
        ),
        HopStar(
          id: 2,
          raDeg: 10.0,
          decDeg: -42.0,
          mag: 3.2,
          name: 'HighAnchor',
          bayer: 'Gam',
          constellation: 'Cen',
        ),
      ];

      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'OmegaCen',
        targetRaDeg: 10.0,
        targetDecDeg: -46.0,
        catalogStars: stars,
        altitudeDegOf: (HopStar star) => star.id == 1 ? 2.0 : 40.0,
      );

      expect(route, isNotNull);
      expect(route!.anchor.id, 2);
      expect(route.anchorLow, isFalse);
      expect(route.anchorRelaxed, isFalse);
      expect(route.anchorAltitudeDeg, closeTo(40.0, 1e-9));
    });

    test('falls back and flags anchorLow when all candidate stars are below threshold', () {
      const List<HopStar> stars = <HopStar>[
        HopStar(id: 1, raDeg: 10.0, decDeg: -50.0, mag: 1.0, name: 'VeryLow'),
        HopStar(id: 2, raDeg: 12.0, decDeg: -48.0, mag: 3.0, name: 'AlsoLow'),
      ];

      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'LowTarget',
        targetRaDeg: 10.0,
        targetDecDeg: -46.0,
        catalogStars: stars,
        altitudeDegOf: (HopStar star) => star.id == 1 ? 2.0 : 5.0,
      );

      expect(route, isNotNull);
      expect(route!.anchorLow, isTrue);
      expect(route.anchorAltitudeDeg, isNotNull);
      expect(route.anchorAltitudeDeg!, lessThan(10.0));
    });

    test('relaxes magnitude when only fainter stars stand high enough', () {
      const List<HopStar> stars = <HopStar>[
        HopStar(id: 1, raDeg: 10.0, decDeg: -50.0, mag: 1.5, name: 'TooLow'),
        HopStar(id: 2, raDeg: 10.0, decDeg: -42.0, mag: 4.2, name: 'HighFaint'),
      ];

      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'LowTarget',
        targetRaDeg: 10.0,
        targetDecDeg: -46.0,
        catalogStars: stars,
        altitudeDegOf: (HopStar star) => star.id == 1 ? 3.0 : 35.0,
      );

      expect(route, isNotNull);
      expect(route!.anchor.id, 2);
      expect(route.anchorLow, isFalse);
      expect(route.anchorRelaxed, isTrue);
      expect(route.anchorRelaxedForAltitude, isTrue);
      expect(route.anchorAltitudeDeg, closeTo(35.0, 1e-9));
    });
  });

  group('StarHopPlanner (real HYG catalog)', () {
    late List<HopStar> realStars;

    setUpAll(() async {
      final File file = File('assets/data/catalog.sqlite');
      final CatalogDatabase db = CatalogDatabase.fromBytes(
        await file.readAsBytes(),
      );
      try {
        final List<StarRow> rows = await db.starsBrighterThan(6.5);
        realStars = <HopStar>[
          for (final StarRow r in rows) HopStar.fromStarRow(r),
        ];
      } finally {
        await db.close();
      }
    });

    test('plans a classic route to M31 (Andromeda Galaxy)', () {
      // M31: RA 10.6847°, Dec +41.2687° (classic hop: Mirach -> μ And -> ν And -> M31)
      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'M31',
        targetRaDeg: 10.6847,
        targetDecDeg: 41.2687,
        catalogStars: realStars,
      );

      expect(route, isNotNull);
      expect(route!.anchor.mag, lessThanOrEqualTo(3.5));
      expect(route.anchorRelaxed, isFalse);
      expect(route.legs.length, inInclusiveRange(1, 5));
      expect(route.totalDistanceDeg, lessThan(15.0));
      expect(route.legs.last.to.isTarget, isTrue);
      expect(route.chartStars, isNotEmpty);
    });

    test('plans a short route to M57 (Ring Nebula) in Lyra', () {
      // M57: RA 283.396°, Dec +33.029° (between Sulafat and Sheliak)
      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'M57',
        targetRaDeg: 283.396,
        targetDecDeg: 33.029,
        catalogStars: realStars,
      );

      expect(route, isNotNull);
      expect(route!.anchor.mag, lessThanOrEqualTo(3.5));
      expect(route.totalDistanceDeg, lessThan(8.0));
      expect(route.legs.first.distanceDeg, lessThan(5.0));
    });

    test('plans a route to M13 (Hercules Cluster) with 1.5° eyepiece FOV', () {
      // M13: RA 250.423°, Dec +36.460° (south of η Her)
      final StarHopRoute? route = StarHopPlanner.plan(
        targetLabel: 'M13',
        targetRaDeg: 250.423,
        targetDecDeg: 36.460,
        catalogStars: realStars,
        config: const StarHopConfig(finderFovDeg: 1.5),
      );

      expect(route, isNotNull);
      expect(route!.legs, isNotEmpty);
      expect(route.finderFovDeg, 1.5);
      expect(route.totalDistanceDeg, lessThan(12.0));
    });
  });
}
