import 'dart:io';

import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart' as sqlite;
import 'package:star_note/core/equipment/equipment_profile.dart';
import 'package:star_note/core/geo/horizon_profile.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/plan/tonight_plan.dart';
import 'package:star_note/core/sky/observability.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/spectrum/spectral_catalog.dart';
import 'package:star_note/core/spectrum/spectral_lines.dart';
import 'package:star_note/core/spectrum/spectrum_plan.dart';
import 'package:star_note/core/store/store.dart';
import 'package:star_note/core/sync/sync.dart';

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('HorizonProfile model', () {
    test('clear and uniform profiles report expected stats and lookups', () {
      final HorizonProfile clear = HorizonProfile.clear();
      expect(clear.hasObstructions, isFalse);
      expect(clear.maxObstructionDeg, 0);
      expect(clear.meanObstructionDeg, 0);
      expect(clear.obstructedFraction, 0);
      expect(clear.altitudeAt(0), 0);
      expect(clear.altitudeAt(183.5), 0);
      expect(clear.isObstructed(90, 0), isFalse);
      expect(clear.isObstructed(90, 10), isFalse);

      final HorizonProfile wall = HorizonProfile.uniform(25);
      expect(wall.hasObstructions, isTrue);
      expect(wall.maxObstructionDeg, 25);
      expect(wall.meanObstructionDeg, 25);
      expect(wall.obstructedFraction, 1.0);
      expect(wall.altitudeAt(123.4), 25);
      expect(wall.isObstructed(123.4, 24.9), isTrue);
      expect(wall.isObstructed(123.4, 25.0), isTrue);
      expect(wall.isObstructed(123.4, 25.1), isFalse);
    });

    test('interpolates linearly and wraps seamlessly across 355° -> 0°', () {
      final HorizonProfile p = HorizonProfile.clear()
          .withBin(0, 20) // 0°
          .withBin(71, 40); // 355°

      expect(p.altitudeAt(0), closeTo(20, 1e-6));
      expect(p.altitudeAt(355), closeTo(40, 1e-6));
      expect(p.altitudeAt(357.5), closeTo(30, 1e-6));
      expect(p.altitudeAt(-2.5), closeTo(30, 1e-6));
      expect(p.altitudeAt(360), closeTo(20, 1e-6));
      expect(p.altitudeAt(2.5), closeTo(10, 1e-6));
    });

    test('fromPoints interpolates sparse control points around 360°', () {
      final HorizonProfile p = HorizonProfile.fromPoints(
        const <({double azimuthDeg, double altitudeDeg})>[
          (azimuthDeg: 0, altitudeDeg: 10),
          (azimuthDeg: 180, altitudeDeg: 50),
        ],
      );
      expect(p.altitudeAt(0), closeTo(10, 0.2));
      expect(p.altitudeAt(90), closeTo(30, 0.2));
      expect(p.altitudeAt(180), closeTo(50, 0.2));
      expect(p.altitudeAt(270), closeTo(30, 0.2));
    });

    test('withPanoramicSegment paints forward, backward, and clamps bounds', () {
      final HorizonProfile forward = HorizonProfile.clear()
          .withPanoramicSegment(
            fromAzimuthDeg: 90,
            fromAltitudeDeg: 10,
            toAzimuthDeg: 180,
            toAltitudeDeg: 40,
          );
      expect(forward.altitudeAt(90), closeTo(10, 0.2));
      expect(forward.altitudeAt(135), closeTo(25, 0.2));
      expect(forward.altitudeAt(180), closeTo(40, 0.2));
      expect(forward.altitudeAt(0), 0);

      final HorizonProfile backward = forward.withPanoramicSegment(
        fromAzimuthDeg: 180,
        fromAltitudeDeg: 0,
        toAzimuthDeg: 90,
        toAltitudeDeg: 0,
      );
      expect(backward.hasObstructions, isFalse);

      // Dragging onto 360° updates bin 0 (0° north) and clamps altitude to 90°.
      final HorizonProfile clamped = HorizonProfile.clear()
          .withPanoramicSegment(
            fromAzimuthDeg: 360,
            fromAltitudeDeg: 120,
            toAzimuthDeg: 360,
            toAltitudeDeg: 120,
          );
      expect(clamped.altitudeAt(0), 90);
    });

    test(
      'withCompassSector updates 45° sector including north wrap-around',
      () {
        final HorizonProfile north = HorizonProfile.clear().withCompassSector(
          0,
          30,
        );
        expect(north.compassSectorAltitude(0), 30);
        expect(north.altitudeAt(0), 30);
        expect(north.altitudeAt(20), 30);
        expect(north.altitudeAt(340), 30);
        expect(north.altitudeAt(45), 0);
        expect(north.altitudeAt(315), 0);
      },
    );

    test('JSON round-trip and strict validation', () {
      final HorizonProfile original = HorizonProfile.clear()
          .withPanoramicSegment(
            fromAzimuthDeg: 45,
            fromAltitudeDeg: 12.5,
            toAzimuthDeg: 225,
            toAltitudeDeg: 37.5,
          );
      final HorizonProfile decoded = HorizonProfile.parseJsonString(
        original.toJsonString(),
      );
      expect(decoded, original);
      expect(decoded.hashCode, original.hashCode);

      expect(
        () => HorizonProfile.fromJson(<String, Object?>{
          'version': 2,
          'altitudesDeg': List<double>.filled(72, 0),
        }),
        throwsFormatException,
      );
      expect(
        () => HorizonProfile.fromJson(<String, Object?>{
          'version': 1,
          'altitudesDeg': List<double>.filled(36, 0),
        }),
        throwsFormatException,
      );
      expect(
        () => HorizonProfile.fromJson(<String, Object?>{
          'version': 1,
          'altitudesDeg': <double>[95, ...List<double>.filled(71, 0)],
        }),
        throwsFormatException,
      );
    });
  });

  group('ObservingSite, UserDatabase v3 migration, and sync persistence', () {
    test(
      'ObservingSite normalizes empty horizon to null and round-trips JSON',
      () {
        final HorizonProfile wall = HorizonProfile.clear().withCompassSector(
          4,
          35,
        );
        final ObservingSite site = ObservingSite(
          id: 'balcony',
          name: 'Balcony',
          latitudeDeg: 25.033,
          longitudeDeg: 121.565,
          elevationM: 25,
          timeZoneId: 'Asia/Taipei',
          horizon: wall,
        );
        expect(site.hasHorizon, isTrue);

        final ObservingSite fromJson = ObservingSite.fromJson(site.toJson());
        expect(fromJson, site);
        expect(fromJson.horizon, wall);

        final ObservingSite cleared = site.copyWith(
          horizon: HorizonProfile.clear(),
        );
        expect(cleared.horizon, isNull);
        expect(cleared.hasHorizon, isFalse);
        expect(cleared.toJson().containsKey('horizon'), isFalse);
      },
    );

    test(
      'DatabaseSiteStore persists horizon and migrates v2 database to v3',
      () async {
        final Directory tmp = Directory.systemTemp.createTempSync(
          'starnote_horizon_v2_',
        );
        addTearDown(() {
          if (tmp.existsSync()) {
            tmp.deleteSync(recursive: true);
          }
        });
        final File dbFile = File(
          '${tmp.path}${Platform.pathSeparator}${UserDatabase.fileName}',
        );

        // Build a schema v2 user.sqlite without the horizon_json column.
        final sqlite.Database raw = sqlite.sqlite3.open(dbFile.path);
        raw.execute('''
        CREATE TABLE user_sites (
          id TEXT NOT NULL PRIMARY KEY,
          name TEXT NOT NULL,
          latitude_deg REAL NOT NULL,
          longitude_deg REAL NOT NULL,
          elevation_m REAL NOT NULL,
          time_zone_id TEXT NOT NULL,
          time_zone_manual INTEGER NOT NULL DEFAULT 0,
          unknown_time_zone_id TEXT,
          sort_order INTEGER NOT NULL DEFAULT 0,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
      ''');
        raw.execute('''
        CREATE TABLE user_preferences (
          id TEXT NOT NULL PRIMARY KEY,
          value TEXT,
          updated_at INTEGER NOT NULL,
          deleted_at INTEGER
        );
      ''');
        raw.execute('''
        INSERT INTO user_sites
          (id, name, latitude_deg, longitude_deg, elevation_m, time_zone_id,
           time_zone_manual, sort_order, updated_at)
        VALUES
          ('old-site', 'Taipei', 25.033, 121.565, 12.0, 'Asia/Taipei', 0, 0, 1000);
      ''');
        raw.execute('PRAGMA user_version = 2;');
        raw.close();

        // Reopen via UserDatabase (triggers v2 -> v3 migration).
        final UserDatabase db = UserDatabase.openFile(dbFile);
        addTearDown(db.close);
        final DatabaseSiteStore store = DatabaseSiteStore(db);

        final SiteBook migrated = await store.load();
        expect(migrated.sites, hasLength(1));
        expect(migrated.sites.first.id, 'old-site');
        expect(migrated.sites.first.horizon, isNull);

        final HorizonProfile roof = HorizonProfile.clear().withCompassSector(
          2,
          40,
        );
        await store.save(
          migrated.put(migrated.sites.first.copyWith(horizon: roof)),
        );
        final SiteBook reloaded = await store.load();
        expect(reloaded.sites.first.horizon, roof);
      },
    );

    test(
      'LocalSyncAdapter replicates site horizonJson between databases',
      () async {
        final UserDatabase dbA = UserDatabase.inMemory();
        final UserDatabase dbB = UserDatabase.inMemory();
        addTearDown(dbA.close);
        addTearDown(dbB.close);

        final DatabaseSiteStore storeA = DatabaseSiteStore(dbA);
        final DatabaseSiteStore storeB = DatabaseSiteStore(dbB);

        final HorizonProfile horizon = HorizonProfile.clear()
            .withCompassSector(0, 20)
            .withCompassSector(4, 45);
        await storeA.save(
          SiteBook(
            sites: <ObservingSite>[
              ObservingSite(
                id: 'site-sync',
                name: 'Roof',
                latitudeDeg: 25.033,
                longitudeDeg: 121.565,
                elevationM: 20,
                timeZoneId: 'Asia/Taipei',
                horizon: horizon,
              ),
            ],
            selectedId: 'site-sync',
          ),
        );

        final MemorySyncRemote remote = MemorySyncRemote();
        final SyncEngine engineA = SyncEngine(
          db: dbA,
          remote: remote,
          deviceId: 'dev-a',
        );
        final SyncEngine engineB = SyncEngine(
          db: dbB,
          remote: remote,
          deviceId: 'dev-b',
        );

        final SyncResult push = await engineA.sync();
        expect(push.isSuccess, isTrue);
        final SyncResult pull = await engineB.sync();
        expect(pull.isSuccess, isTrue);

        final SiteBook synced = await storeB.load();
        expect(synced.sites, hasLength(1));
        expect(synced.sites.first.horizon, horizon);
      },
    );
  });

  group('ObservabilityModel, TonightPlanner, and SpectrumPlanner exclusion', () {
    test('ObservabilityModel returns score 0 and LimitingFactor.horizon when blocked', () {
      const TargetPhotometry m42 = TargetPhotometry(
        magnitude: 4.0,
        majorArcmin: 65,
        minorArcmin: 60,
      );
      final Instrument scope = Instrument.telescope(apertureMm: 100);
      final SkyBrightness sky = SkyBrightness.fromSqm(21.0);

      final Observability clear = ObservabilityModel.score(
        target: m42,
        altitudeDeg: 35,
        darkSky: sky,
        sunAltitudeDeg: -20,
        instrument: scope,
        horizonAltitudeDeg: 20,
      );
      expect(clear.score, greaterThan(60));
      expect(clear.limitingFactor, LimitingFactor.none);

      final Observability blocked = ObservabilityModel.score(
        target: m42,
        altitudeDeg: 35,
        darkSky: sky,
        sunAltitudeDeg: -20,
        instrument: scope,
        horizonAltitudeDeg: 40,
      );
      expect(blocked.score, 0);
      expect(blocked.limitingFactor, LimitingFactor.horizon);
      expect(blocked.marginMag, isNull);
    });

    test(
      'TonightPlanner excludes obstructed windows from scoring and schedule',
      () {
        final ObservingSite clearSite = ObservingSite(
          id: 'clear',
          name: 'Clear',
          latitudeDeg: 25.033,
          longitudeDeg: 121.565,
          elevationM: 50,
          timeZoneId: 'Asia/Taipei',
        );
        // 85° wall everywhere blocks all non-zenith targets.
        final ObservingSite blockedAllSite = clearSite.copyWith(
          horizon: HorizonProfile.uniform(85),
        );
        // 60° wall in the west (225°..315°) blocks targets setting in the west
        // while leaving eastern/southern sky open.
        final HorizonProfile westWall = HorizonProfile.clear()
            .withCompassSector(5, 60)
            .withCompassSector(6, 60)
            .withCompassSector(7, 60);
        final ObservingSite westBlockedSite = clearSite.copyWith(
          horizon: westWall,
        );

        final List<CatalogCandidate> candidates = <CatalogCandidate>[
          const CatalogCandidate(
            id: 'NGC1976',
            designation: 'M42',
            englishName: 'Orion Nebula',
            category: TargetCategory.nebula,
            raHours: 5.588,
            decDeg: -5.391,
            photometry: TargetPhotometry(
              magnitude: 4.0,
              majorArcmin: 65,
              minorArcmin: 60,
            ),
            messierNumber: 42,
          ),
          const CatalogCandidate(
            id: 'NGC0224',
            designation: 'M31',
            englishName: 'Andromeda Galaxy',
            category: TargetCategory.galaxy,
            raHours: 0.712,
            decDeg: 41.269,
            photometry: TargetPhotometry(
              magnitude: 3.4,
              majorArcmin: 178,
              minorArcmin: 63,
            ),
            messierNumber: 31,
          ),
        ];
        final Instrument scope = Instrument.telescope(apertureMm: 100);
        final SkyBrightness sky = SkyBrightness.fromSqm(21.0);
        const LocalDate date = LocalDate(2026, 12, 15);

        final TonightPlan clearPlan = TonightPlanner.build(
          site: clearSite,
          eveningDate: date,
          instrument: scope,
          darkSky: sky,
          candidates: candidates,
        );
        expect(clearPlan.visibleCount, 2);
        expect(clearPlan.schedule.entries, isNotEmpty);

        final TonightPlan blockedAllPlan = TonightPlanner.build(
          site: blockedAllSite,
          eveningDate: date,
          instrument: scope,
          darkSky: sky,
          candidates: candidates,
        );
        expect(blockedAllPlan.visibleCount, 0);
        expect(blockedAllPlan.schedule.entries, isEmpty);
        for (final PlannedTarget t in blockedAllPlan.targets) {
          expect(t.bestScore, 0);
          expect(t.bestLimitingFactor, LimitingFactor.horizon);
          expect(t.visibleSpans, isEmpty);
        }

        final TonightPlan westPlan = TonightPlanner.build(
          site: westBlockedSite,
          eveningDate: date,
          instrument: scope,
          darkSky: sky,
          candidates: candidates,
        );
        // Every sample where the target is behind the western wall must have
        // score 0, and every scheduled slot must start unobstructed.
        for (final PlannedTarget t in westPlan.targets) {
          for (int i = 0; i < t.track.positions.length; i++) {
            final pos = t.track.positions[i];
            if (westWall.isObstructed(pos.azimuthDeg, pos.altitudeDeg)) {
              expect(t.track.scores[i], 0);
            }
          }
          if (t.scheduled != null) {
            expect(
              westWall.isObstructed(
                t.scheduled!.position.azimuthDeg,
                t.scheduled!.position.altitudeDeg,
              ),
              isFalse,
            );
          }
        }
        // M42's total visible duration must shrink when the west is blocked.
        final PlannedTarget clearM42 = clearPlan.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == 'NGC1976',
        );
        final PlannedTarget westM42 = westPlan.targets.firstWhere(
          (PlannedTarget t) => t.candidate.id == 'NGC1976',
        );
        final Duration clearVis = clearM42.visibleSpans.fold(
          Duration.zero,
          (Duration sum, span) => sum + span.duration,
        );
        final Duration westVis = westM42.visibleSpans.fold(
          Duration.zero,
          (Duration sum, span) => sum + span.duration,
        );
        expect(westVis, lessThan(clearVis));
      },
    );

    test(
      'SpectrumPlanner excludes targets completely behind horizon obstruction',
      () {
        final ObservingSite clearSite = ObservingSite(
          id: 'sp-clear',
          name: 'Clear',
          latitudeDeg: 25.033,
          longitudeDeg: 121.565,
          elevationM: 50,
          timeZoneId: 'Asia/Taipei',
        );
        final ObservingSite blockedSite = clearSite.copyWith(
          horizon: HorizonProfile.uniform(85),
        );
        final SpectrumCatalogData catalog = SpectrumCatalogData(
          tourCandidatesByClass: <SpectralClass, List<SpectralTargetSpec>>{
            SpectralClass.a: const <SpectralTargetSpec>[
              SpectralTargetSpec(
                id: 'sirius',
                designation: 'α CMa',
                englishName: 'Sirius',
                category: SpectralTargetCategory.obafgkmTour,
                spectralType: 'A1V',
                raHours: 6.752,
                decDeg: -16.716,
                magnitude: -1.46,
                keyLines: <SpectralLine>[],
              ),
            ],
          },
          a0vStandards: const <SpectralTargetSpec>[],
          specialStars: const <SpectralTargetSpec>[],
          emissionNebulae: const <SpectralTargetSpec>[],
        );
        final EquipmentProfile eq = EquipmentProfile(
          id: 'eq',
          name: '100mm',
          opticsKind: OpticsKind.telescope,
          apertureMm: 100,
          spectrograph: SpectrographKind.transmissionGrating,
        );

        final SpectrumPlan clearPlan = SpectrumPlanner.build(
          site: clearSite,
          eveningDate: const LocalDate(2026, 12, 15),
          equipment: eq,
          darkSky: SkyBrightness.fromSqm(21.0),
          catalog: catalog,
        );
        expect(clearPlan.obafgkmTour, hasLength(1));

        final SpectrumPlan blockedPlan = SpectrumPlanner.build(
          site: blockedSite,
          eveningDate: const LocalDate(2026, 12, 15),
          equipment: eq,
          darkSky: SkyBrightness.fromSqm(21.0),
          catalog: catalog,
        );
        expect(blockedPlan.obafgkmTour, isEmpty);
      },
    );
  });
}
