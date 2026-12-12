import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:star_note/app.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/place_search.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/core/geo/time_zone_grid.dart';
import 'package:star_note/features/location/site_controller.dart';
import 'package:star_note/features/location/site_editor_page.dart';
import 'package:star_note/features/settings/locale_controller.dart';

final TimeZoneGrid _grid = TimeZoneGrid.parse(
  File('assets/geo/timezones.bin').readAsBytesSync(),
);

const String _maunaKea = '''
[
  {"lat": "19.8207", "lon": "-155.4681", "category": "natural",
   "type": "peak",
   "display_name": "Mauna Kea, Hawaiʻi County, Hawaii, United States"},
  {"lat": "19.7612", "lon": "-155.4561", "category": "tourism",
   "type": "information",
   "display_name": "Mauna Kea Visitor Information Station, Hawaiʻi County, Hawaii, United States"}
]
''';

void main() {
  late MemorySiteStore store;
  late SiteController sites;
  late List<Uri> sent;
  late List<Object> replies;

  setUp(() async {
    store = MemorySiteStore();
    sites = SiteController(store, newId: () => 'new');
    await sites.load();
    sent = <Uri>[];
    replies = <Object>[];
  });

  tearDown(() => sites.dispose());

  NominatimPlaceSearch places() => NominatimPlaceSearch(
    get: (Uri uri, Map<String, String> _) async {
      sent.add(uri);
      final Object r = replies.removeAt(0);
      if (r is HttpReply) {
        return r;
      }
      throw r;
    },
    wait: (Duration _) async {},
  );

  Future<void> openEditor(WidgetTester tester, {Locale? locale}) async {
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
        placeSearch: places(),
        localeController: lc,
        home: const SiteEditorPage(),
      ),
    );
    await tester.pumpAndSettle();
  }

  Finder query() => find.byKey(const ValueKey<String>('placeQuery'));
  Finder status() => find.byKey(const ValueKey<String>('placeStatus'));
  Finder field(SiteField f) => find.byKey(ValueKey<SiteField>(f));
  String textOf(WidgetTester tester, Finder f) =>
      tester.widget<TextField>(f).controller!.text;

  testWidgets('typing sends nothing; a found place fills the editor', (
    WidgetTester tester,
  ) async {
    await openEditor(tester);
    await tester.tap(find.byKey(const ValueKey<String>('findPlace')));
    await tester.pumpAndSettle();
    expect(find.text('Find a place'), findsOneWidget);
    expect(
      find.byKey(const ValueKey<String>('osmAttribution')),
      findsOneWidget,
    );
    expect(find.textContaining('© OpenStreetMap contributors'), findsOneWidget);

    await tester.enterText(query(), 'Mauna');
    await tester.enterText(query(), 'Mauna Kea');
    await tester.pump();
    expect(sent, isEmpty);

    replies.add((status: 200, body: _maunaKea));
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(sent, hasLength(1));
    expect(sent.single.queryParameters['q'], 'Mauna Kea');
    expect(sent.single.queryParameters['accept-language'], 'en');
    expect(find.text('Mauna Kea Visitor Information Station'), findsOneWidget);
    expect(find.text('19.8207° N  155.4681° W'), findsOneWidget);

    await tester.tap(find.widgetWithText(InkWell, 'Mauna Kea').first);
    await tester.pumpAndSettle();

    expect(find.text('New location'), findsOneWidget);
    expect(textOf(tester, field(SiteField.name)), 'Mauna Kea');
    expect(textOf(tester, field(SiteField.latitude)), '19.8207');
    expect(textOf(tester, field(SiteField.longitude)), '-155.4681');
    expect(textOf(tester, field(SiteField.elevation)), '');
    expect(find.textContaining('enter the elevation yourself'), findsOneWidget);
    expect(find.textContaining('Pacific/Honolulu'), findsOneWidget);
  });

  testWidgets('a name already typed is kept and used as the query', (
    WidgetTester tester,
  ) async {
    await openEditor(tester);
    await tester.enterText(field(SiteField.name), 'Observatory road');
    await tester.tap(find.byKey(const ValueKey<String>('findPlace')));
    await tester.pumpAndSettle();
    expect(textOf(tester, query()), 'Observatory road');

    replies.add((status: 200, body: _maunaKea));
    await tester.tap(find.byKey(const ValueKey<String>('placeSearchButton')));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, 'Mauna Kea').first);
    await tester.pumpAndSettle();
    expect(textOf(tester, field(SiteField.name)), 'Observatory road');
    expect(textOf(tester, field(SiteField.latitude)), '19.8207');
  });

  testWidgets('no results and errors are explained', (
    WidgetTester tester,
  ) async {
    await openEditor(tester);
    await tester.tap(find.byKey(const ValueKey<String>('findPlace')));
    await tester.pumpAndSettle();

    replies.add((status: 200, body: '[]'));
    await tester.enterText(query(), 'Nowhere at all');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(status()).data, startsWith('Nothing found.'));

    replies.add((status: 429, body: ''));
    await tester.enterText(query(), 'Somewhere');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(tester.widget<Text>(status()).data, contains('busy or refused'));

    // Repeating a search that already answered does not ask again.
    await tester.enterText(query(), 'nowhere   at all');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(sent, hasLength(2));
    expect(tester.widget<Text>(status()).data, startsWith('Nothing found.'));
  });

  testWidgets('an unexpected failure ends the search; it can be retried', (
    WidgetTester tester,
  ) async {
    await openEditor(tester);
    await tester.tap(find.byKey(const ValueKey<String>('findPlace')));
    await tester.pumpAndSettle();
    Finder button() => find.byKey(const ValueKey<String>('placeSearchButton'));

    // Not an IOException, so the client passes it through unclassified.
    replies.add(StateError('something nobody expected'));
    await tester.enterText(query(), 'Mauna Kea');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      tester.widget<Text>(status()).data,
      startsWith('The search service sent an answer'),
    );
    expect(tester.widget<TextButton>(button()).onPressed, isNotNull);

    replies.add(const HandshakeException('certificate verify failed'));
    await tester.tap(button());
    await tester.pumpAndSettle();
    expect(sent, hasLength(2));
    expect(
      tester.widget<Text>(status()).data,
      startsWith('Could not reach the search service'),
    );
    expect(tester.widget<TextButton>(button()).onPressed, isNotNull);

    replies.add((status: 200, body: _maunaKea));
    await tester.tap(button());
    await tester.pumpAndSettle();
    expect(sent, hasLength(3));
    expect(find.text('Mauna Kea Visitor Information Station'), findsOneWidget);
  });

  testWidgets('Chinese: names asked for in zh-TW, text localized', (
    WidgetTester tester,
  ) async {
    await openEditor(tester, locale: const Locale('zh', 'TW'));
    await tester.tap(find.text('用地名搜尋'));
    await tester.pumpAndSettle();
    expect(find.text('搜尋地點'), findsOneWidget);
    expect(find.textContaining('© OpenStreetMap 貢獻者'), findsOneWidget);

    replies.add((status: 200, body: '[]'));
    await tester.enterText(query(), '合歡山');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(sent.single.queryParameters['accept-language'], 'zh-TW');
    expect(find.textContaining('找不到'), findsOneWidget);
  });

  testWidgets('narrow phone width: long names do not overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await openEditor(tester);
    await tester.tap(find.byKey(const ValueKey<String>('findPlace')));
    await tester.pumpAndSettle();
    replies.add((
      status: 200,
      body:
          '[{"lat": "24.1", "lon": "121.2", "display_name": '
          '"A very long place name that keeps going and going, with many '
          'administrative levels, district, county, province, country"}]',
    ));
    await tester.enterText(query(), 'long');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(store.book.sites, isEmpty);
  });

  testWidgets('a long place name is cut to the name limit', (
    WidgetTester tester,
  ) async {
    await openEditor(tester);
    await tester.tap(find.byKey(const ValueKey<String>('findPlace')));
    await tester.pumpAndSettle();
    final String long = 'N' * (ObservingSite.maxNameLength + 20);
    replies.add((
      status: 200,
      body: '[{"lat": "1", "lon": "2", "display_name": "$long, Somewhere"}]',
    ));
    await tester.enterText(query(), 'long');
    await tester.testTextInput.receiveAction(TextInputAction.search);
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(InkWell, long));
    await tester.pumpAndSettle();
    expect(
      textOf(tester, field(SiteField.name)),
      'N' * ObservingSite.maxNameLength,
    );
  });
}
