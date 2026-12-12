import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';

void main() {
  late Directory temp;
  late Directory dir;

  setUp(() {
    temp = Directory.systemTemp.createTempSync('star_note_sites_');
    // A folder that does not exist yet, like on first run.
    dir = Directory('${temp.path}${Platform.pathSeparator}app');
  });

  tearDown(() => temp.deleteSync(recursive: true));

  final ObservingSite taipei = ObservingSite(
    id: 't',
    name: '台北',
    latitudeDeg: 25.033,
    longitudeDeg: 121.565,
    elevationM: 10,
    timeZoneId: 'Asia/Taipei',
  );

  test('first run: no file gives an empty book', () async {
    final SiteBook b = await FileSiteStore(dir).load();
    expect(b.sites, isEmpty);
    expect(dir.existsSync(), isFalse);
  });

  test('save creates the folder and load reads it back', () async {
    final FileSiteStore store = FileSiteStore(dir);
    await store.save(SiteBook().put(taipei));
    final SiteBook b = await FileSiteStore(dir).load();
    expect(b.sites, <ObservingSite>[taipei]);
    expect(b.selectedId, 't');
    // No temporary file is left behind.
    expect(
      dir.listSync().map((FileSystemEntity e) => e.uri.pathSegments.last),
      <String>[FileSiteStore.fileName],
    );
  });

  test('save replaces the previous book', () async {
    final FileSiteStore store = FileSiteStore(dir);
    await store.save(SiteBook().put(taipei));
    await store.save(SiteBook());
    expect((await store.load()).sites, isEmpty);
  });

  test('unreadable file: load throws, set aside keeps it', () async {
    final FileSiteStore store = FileSiteStore(dir);
    dir.createSync(recursive: true);
    store.file.writeAsStringSync('{"formatVersion": 1, "sites": [');
    await expectLater(store.load(), throwsFormatException);

    final String? moved = await store.setAsideUnreadable();
    expect(moved, isNotNull);
    expect(File(moved!).readAsStringSync(), '{"formatVersion": 1, "sites": [');
    expect(moved, contains('.unreadable-'));
    expect(store.file.existsSync(), isFalse);
    expect((await store.load()).sites, isEmpty);
  });

  test('set aside with no file does nothing', () async {
    expect(await FileSiteStore(dir).setAsideUnreadable(), isNull);
  });

  test('memory store counts saves', () async {
    final MemorySiteStore store = MemorySiteStore();
    await store.save(SiteBook().put(taipei));
    expect(store.saves, 1);
    expect((await store.load()).sites, <ObservingSite>[taipei]);
  });
}
