import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/features/location/locations_page.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/site_editor_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';

final TimeZoneGrid _grid = TimeZoneGrid.parse(
  File('assets/geo/timezones.bin').readAsBytesSync(),
);

ObservingSite _site(String id, String name, double lat, double lon) =>
    ObservingSite(
      id: id,
      name: name,
      latitudeDeg: lat,
      longitudeDeg: lon,
      elevationM: 100,
      timeZoneId: 'Asia/Taipei',
    );

void main() {
  late MemorySiteStore store;
  late SiteController sites;

  setUp(() async {
    store = MemorySiteStore();
    sites = SiteController(store, newId: () => 'new');
    await sites.load();
  });

  tearDown(() => sites.dispose());

  Future<void> pumpApp(WidgetTester tester, {Locale? locale}) async {
    final LocaleController? lc = locale == null
        ? null
        : LocaleController(locale);
    if (lc != null) {
      addTearDown(lc.dispose);
    }
    await tester.pumpWidget(
      StarNoteApp(
        siteController: sites,
        timeZones: TimeZoneGridSource.ready(_grid),
        localeController: lc,
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openLocations(
    WidgetTester tester, {
    String label = 'Locations',
  }) async {
    final Finder railLink = find.byKey(
      const ValueKey<String>('shell-rail-locations'),
    );
    if (railLink.evaluate().isNotEmpty) {
      await tester.tap(railLink);
    } else {
      await tester.tap(find.byIcon(Icons.more_horiz));
      await tester.pumpAndSettle();
      await tester.tap(find.text(label).last);
    }
    await tester.pumpAndSettle();
  }

  Future<void> tapVisible(WidgetTester tester, Finder f) async {
    // The editor is a lazy list: rows below the fold are not built yet.
    if (f.evaluate().isEmpty) {
      await tester.scrollUntilVisible(
        f,
        200,
        // Text fields have their own scrollables; use the page's list.
        scrollable: find
            .descendant(
              of: find.byType(ListView).last,
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tester.ensureVisible(f);
    await tester.pumpAndSettle();
    await tester.tap(f);
    await tester.pumpAndSettle();
  }

  Finder field(SiteField f) => find.byKey(ValueKey<SiteField>(f));

  testWidgets('home shows that no location is chosen', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    expect(find.text('No location chosen'), findsOneWidget);
    await openLocations(tester);
    expect(find.textContaining('No saved locations yet'), findsOneWidget);
  });

  testWidgets('add a location: the time zone follows the coordinates', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await openLocations(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Add'));
    await tester.pumpAndSettle();
    expect(find.text('New location'), findsOneWidget);

    await tester.enterText(field(SiteField.name), '  Hehuan  ');
    await tester.enterText(field(SiteField.latitude), '24°08′13″N');
    await tester.enterText(field(SiteField.longitude), '121.27');
    await tester.enterText(field(SiteField.elevation), '3275');
    await tester.pump();
    expect(find.text('Asia/Taipei  UTC+08:00'), findsOneWidget);
    expect(find.text('Found from the coordinates.'), findsOneWidget);

    // Moving the point to Sydney changes the zone with it.
    await tester.enterText(field(SiteField.latitude), '-33.868');
    await tester.enterText(field(SiteField.longitude), '151.209');
    await tester.pump();
    expect(find.textContaining('Australia/Sydney'), findsOneWidget);
    await tester.enterText(field(SiteField.latitude), '24°08′13″N');
    await tester.enterText(field(SiteField.longitude), '121.27');
    await tester.pump();

    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

    expect(find.text('Locations'), findsOneWidget);
    expect(find.text('Hehuan'), findsOneWidget);
    expect(find.text('in use'), findsOneWidget);
    expect(find.text('24.1369° N  121.2700° E  3275 m'), findsOneWidget);
    expect(find.text('Asia/Taipei  UTC+08:00'), findsOneWidget);

    final ObservingSite saved = store.book.sites.single;
    expect(saved.name, 'Hehuan');
    expect(saved.latitudeDeg, closeTo(24 + 8 / 60 + 13 / 3600, 1e-12));
    expect(saved.timeZoneId, 'Asia/Taipei');
    expect(saved.timeZoneManual, isFalse);
    expect(store.book.selectedId, 'new');

    // Back on the home screen the new site is in use.
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Hehuan'), findsOneWidget);
    expect(find.text('24.1369° N  121.2700° E'), findsOneWidget);
  });

  testWidgets('invalid input is explained and nothing is saved', (
    WidgetTester tester,
  ) async {
    await pumpApp(tester);
    await openLocations(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Add'));
    await tester.pumpAndSettle();

    // No errors before the first attempt.
    expect(find.text('Enter a name.'), findsNothing);
    await tester.enterText(field(SiteField.latitude), '95');
    await tester.enterText(field(SiteField.longitude), '25N');
    await tester.enterText(field(SiteField.elevation), '12000');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));

    expect(find.text('Enter a name.'), findsOneWidget);
    expect(find.text('Not a latitude between −90° and 90°.'), findsOneWidget);
    expect(
      find.text('Not a longitude between −180° and 180°.'),
      findsOneWidget,
    );
    expect(
      find.text('Elevation must be between −500 and 9000 m.'),
      findsOneWidget,
    );
    expect(store.saves, 0);

    // Errors clear as the fields are fixed.
    await tester.enterText(field(SiteField.name), 'Home');
    await tester.pump();
    expect(find.text('Enter a name.'), findsNothing);
  });

  testWidgets('leaving a filled form asks first', (WidgetTester tester) async {
    await pumpApp(tester);
    await openLocations(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.enterText(field(SiteField.name), 'Home');
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsOneWidget);

    await tester.tap(find.text('Keep editing'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey<String>('site-discard')));
    await tester.pumpAndSettle();
    expect(field(SiteField.name), findsNothing);
    expect(store.saves, 0);

    // An untouched form closes without a question.
    await tester.tap(find.widgetWithText(TextButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('Discard changes?'), findsNothing);
    expect(field(SiteField.name), findsNothing);
  });

  testWidgets('time zone set by hand', (WidgetTester tester) async {
    await pumpApp(tester);
    await openLocations(tester);
    await tester.tap(find.widgetWithText(TextButton, 'Add'));
    await tester.pumpAndSettle();
    await tester.enterText(field(SiteField.name), 'Border');
    await tester.enterText(field(SiteField.latitude), '25.033');
    await tester.enterText(field(SiteField.longitude), '121.565');
    await tester.pump();

    await tapVisible(tester, find.byKey(const ValueKey<String>('manualZone')));
    // Starts from the zone found for the coordinates.
    expect(
      tester.widget<TextField>(field(SiteField.timeZone)).controller?.text,
      'Asia/Taipei',
    );
    expect(find.text('Found from the coordinates.'), findsNothing);

    await tester.enterText(field(SiteField.timeZone), 'Asia/Atlantis');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('Not a known time zone.'), findsOneWidget);
    expect(store.saves, 0);

    await tester.enterText(field(SiteField.timeZone), ' Asia/Tokyo ');
    await tester.pump();
    await tester.ensureVisible(
      find.text('Asia/Tokyo  UTC+09:00', skipOffstage: false),
    );
    await tester.pump();
    expect(find.text('Asia/Tokyo  UTC+09:00'), findsOneWidget);
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
    final ObservingSite saved = store.book.sites.single;
    expect(saved.timeZoneId, 'Asia/Tokyo');
    expect(saved.timeZoneManual, isTrue);
  });

  testWidgets('tapping a row puts it in use and returns', (
    WidgetTester tester,
  ) async {
    await sites.put(_site('a', 'Taipei', 25.033, 121.565));
    await sites.put(_site('b', 'Kenting', 21.95, 120.8));
    await sites.select('a');
    await pumpApp(tester);
    expect(find.text('Taipei'), findsOneWidget);

    await openLocations(tester);
    await tester.tap(find.text('Kenting'));
    await tester.pumpAndSettle();
    // Back on the home screen.
    expect(find.byType(LocationsPage), findsNothing);
    expect(find.text('Kenting'), findsOneWidget);
    expect(store.book.selectedId, 'b');
  });

  testWidgets('edit, then delete with confirmation', (
    WidgetTester tester,
  ) async {
    await sites.put(_site('a', 'Taipei', 25.033, 121.565));
    await sites.put(_site('b', 'Kenting', 21.95, 120.8));
    await pumpApp(tester);
    await openLocations(tester);

    await tester.tap(find.widgetWithText(TextButton, 'Edit').first);
    await tester.pumpAndSettle();
    expect(find.text('Edit location'), findsOneWidget);
    expect(
      tester.widget<TextField>(field(SiteField.latitude)).controller?.text,
      '25.033',
    );
    await tester.enterText(field(SiteField.name), 'Taipei rooftop');
    await tapVisible(tester, find.widgetWithText(FilledButton, 'Save'));
    expect(find.text('Taipei rooftop'), findsOneWidget);
    expect(store.book.byId('a')?.name, 'Taipei rooftop');
    // Editing does not change which site is in use.
    expect(store.book.selectedId, 'b');

    await tester.tap(find.widgetWithText(TextButton, 'Edit').last);
    await tester.pumpAndSettle();
    await tapVisible(tester, find.text('Delete this location'));
    expect(find.text('Delete “Kenting”?'), findsOneWidget);
    // Cancel keeps it.
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(store.book.byId('b'), isNotNull);

    await tapVisible(tester, find.text('Delete this location'));
    await tester.tap(find.widgetWithText(TextButton, 'Delete'));
    await tester.pumpAndSettle();
    expect(find.text('Kenting'), findsNothing);
    expect(store.book.sites.map((ObservingSite s) => s.id), <String>['a']);
    expect(store.book.selectedId, 'a');
  });

  testWidgets('a file that could not be read is mentioned', (
    WidgetTester tester,
  ) async {
    final SiteController broken = SiteController(_UnreadableStore());
    addTearDown(broken.dispose);
    await broken.load();
    await tester.pumpWidget(
      StarNoteApp(
        siteController: broken,
        timeZones: TimeZoneGridSource.ready(_grid),
      ),
    );
    await tester.pumpAndSettle();
    await openLocations(tester);
    expect(find.textContaining('sites.json.unreadable-1'), findsOneWidget);
  });

  testWidgets('a locked file and missing storage are mentioned', (
    WidgetTester tester,
  ) async {
    final SiteController locked = SiteController(
      _LockedStore(),
      sessionOnly: true,
    );
    addTearDown(locked.dispose);
    await locked.load();
    await tester.pumpWidget(
      StarNoteApp(
        siteController: locked,
        timeZones: TimeZoneGridSource.ready(_grid),
      ),
    );
    await tester.pumpAndSettle();
    await openLocations(tester);
    expect(find.textContaining('could not be opened'), findsOneWidget);
    expect(find.textContaining('no folder'), findsOneWidget);
  });

  testWidgets('sites with a replaced time zone are named', (
    WidgetTester tester,
  ) async {
    final SiteController zoned = SiteController(_ZoneStore());
    addTearDown(zoned.dispose);
    await zoned.load();
    await tester.pumpWidget(
      StarNoteApp(
        siteController: zoned,
        timeZones: TimeZoneGridSource.ready(_grid),
      ),
    );
    await tester.pumpAndSettle();
    await openLocations(tester);
    expect(
      find.textContaining('saved for Hut, Ridge is not in'),
      findsOneWidget,
    );
    expect(find.textContaining('Etc/GMT-8'), findsNWidgets(2));
  });

  testWidgets(
    'sites with a replaced time zone resolved from coordinates show new zone',
    (WidgetTester tester) async {
      final SiteController zoned = SiteController(
        _ZoneStore(),
        timeZones: TimeZoneGridSource.ready(_grid),
      );
      addTearDown(zoned.dispose);
      await zoned.load();
      await tester.pumpWidget(
        StarNoteApp(
          siteController: zoned,
          timeZones: TimeZoneGridSource.ready(_grid),
        ),
      );
      await tester.pumpAndSettle();
      await openLocations(tester);
      expect(
        find.textContaining(
          'updated from the coordinates (Hut → Asia/Taipei, Ridge → Asia/Taipei)',
        ),
        findsOneWidget,
      );
      expect(find.textContaining('Asia/Taipei'), findsWidgets);
    },
  );

  for (final Size size in const <Size>[Size(360, 780), Size(1440, 900)]) {
    testWidgets('fits ${size.width.toInt()} wide in Chinese', (
      WidgetTester tester,
    ) async {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await sites.put(
        ObservingSite(
          id: 'a',
          name: '合歡山武嶺停車場旁邊的觀星平台（冬季常有積雪請注意）',
          latitudeDeg: -89.99999,
          longitudeDeg: -179.99999,
          elevationM: -430,
          timeZoneId: 'Pacific/Chatham',
        ),
      );
      await pumpApp(tester, locale: const Locale('zh', 'TW'));
      await openLocations(tester, label: '地點');
      expect(find.text('使用中'), findsOneWidget);
      expect(tester.takeException(), isNull);

      await tester.tap(find.widgetWithText(TextButton, '編輯'));
      await tester.pumpAndSettle();
      await tapVisible(
        tester,
        find.byKey(const ValueKey<String>('manualZone')),
      );
      await tapVisible(tester, find.widgetWithText(FilledButton, '儲存'));
      expect(tester.takeException(), isNull);
    });
  }
}

class _UnreadableStore extends MemorySiteStore {
  @override
  Future<SiteBook> load({ZoneReplaced? onZoneReplaced}) async =>
      throw const FormatException('broken');

  @override
  Future<String?> setAsideUnreadable() async =>
      r'C:\data\sites.json.unreadable-1';
}

class _LockedStore extends MemorySiteStore {
  @override
  Future<SiteBook> load({ZoneReplaced? onZoneReplaced}) async =>
      throw const FileSystemException('locked', r'C:\data\sites.json');
}

class _ZoneStore extends MemorySiteStore {
  @override
  Future<SiteBook> load({ZoneReplaced? onZoneReplaced}) async {
    String site(String id, String name) =>
        '{"id": "$id", "name": "$name", "lat": 24, "lon": 121, '
        '"elevationM": 0, "timeZone": "Asia/Formosa-Old", '
        '"timeZoneManual": false}';
    return SiteBook.parse(
      '{"formatVersion": 1, "selected": "a", "sites": '
      '[${site('a', 'Hut')}, ${site('b', 'Ridge')}]}',
      onZoneReplaced: onZoneReplaced,
    );
  }
}
