import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/time_zone_rules.dart';
import 'package:star_note/core/sky/sky_brightness.dart';
import 'package:star_note/core/store/database_site_store.dart';
import 'package:star_note/core/store/user_database.dart';

ObservingSite _site([SkyBrightness? sky]) => ObservingSite(
  id: 'a',
  name: 'Home',
  latitudeDeg: 25,
  longitudeDeg: 121,
  elevationM: 10,
  timeZoneId: 'Asia/Taipei',
  skyOverride: sky,
);

void main() {
  setUpAll(TimeZoneRules.ensureInitialized);

  test('a Bortle class or meter reading survives saving', () {
    for (final SkyBrightness sky in <SkyBrightness>[
      for (int b = 1; b <= 9; b++) SkyBrightness.fromBortle(b),
      SkyBrightness.fromSqm(21.34),
    ]) {
      final SiteBook back = SiteBook.parse(
        SiteBook(sites: <ObservingSite>[_site(sky)]).toJsonString(),
      );
      expect(back.sites.single.skyOverride, sky);
    }
  });

  test('atlas values are not an override; old or odd files read as auto', () {
    expect(_site(SkyBrightness.fromArtificialRatio(1)).skyOverride, isNull);
    final Map<String, Object> json = _site().toJson();
    expect(json.containsKey('sky'), isFalse);
    expect(ObservingSite.fromJson(json).skyOverride, isNull);
    for (final Object bad in <Object>['bortle:12', 'sqm:99', 'lux:3', 7]) {
      expect(
        ObservingSite.fromJson(<String, Object?>{...json, 'sky': bad})
            .skyOverride,
        isNull,
      );
    }
  });

  test('the database keeps it and can go back to automatic', () async {
    final Directory dir = Directory.systemTemp.createTempSync('sn_sky');
    addTearDown(() => dir.deleteSync(recursive: true));
    final UserDatabase db = UserDatabase.openDirectory(dir);
    addTearDown(db.close);
    final DatabaseSiteStore store = DatabaseSiteStore(db);
    await store.save(
      SiteBook(sites: <ObservingSite>[_site(SkyBrightness.fromSqm(20.5))]),
    );
    expect(
      (await store.load()).sites.single.skyOverride,
      SkyBrightness.fromSqm(20.5),
    );
    await store.save(SiteBook(sites: <ObservingSite>[_site()]));
    expect((await store.load()).sites.single.skyOverride, isNull);
  });
}
