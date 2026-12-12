import 'dart:async';
import 'dart:io' show FileSystemException;

import 'package:flutter_test/flutter_test.dart';
import 'package:star_note/core/geo/observing_site.dart';
import 'package:star_note/core/geo/site_store.dart';
import 'package:star_note/features/location/site_controller.dart';

ObservingSite _site(String id) => ObservingSite(
  id: id,
  name: id,
  latitudeDeg: 25,
  longitudeDeg: 121,
  elevationM: 0,
  timeZoneId: 'Asia/Taipei',
);

/// A store whose saves finish only when the test says so, and whose reads
/// can fail like a corrupt file.
class _SlowStore implements SiteStore {
  final List<Completer<void>> pending = <Completer<void>>[];
  final List<SiteBook> written = <SiteBook>[];
  bool unreadable = false;
  bool locked = false;
  bool setAside = false;

  @override
  Future<SiteBook> load({ZoneReplaced? onZoneReplaced}) async {
    if (unreadable) {
      throw const FormatException('broken');
    }
    if (locked) {
      throw const FileSystemException('locked', '/data/sites.json');
    }
    return SiteBook().put(_site('saved'));
  }

  @override
  Future<void> save(SiteBook book) async {
    final Completer<void> c = Completer<void>();
    pending.add(c);
    await c.future;
    written.add(book);
  }

  @override
  Future<String?> setAsideUnreadable() async {
    setAside = true;
    return '/data/sites.json.unreadable-1';
  }
}

class _FailingStore extends MemorySiteStore {
  @override
  Future<void> save(SiteBook book) async =>
      throw const FileSystemLikeException();
}

class FileSystemLikeException implements Exception {
  const FileSystemLikeException();
}

/// Loads one site whose stored zone the tz database does not know.
class _ZoneStore implements SiteStore {
  _ZoneStore(this.inner);

  final MemorySiteStore inner;

  @override
  Future<SiteBook> load({ZoneReplaced? onZoneReplaced}) async => SiteBook.parse(
    '{"formatVersion": 1, "selected": "old", "sites": [{"id": "old", '
    '"name": "old", "lat": 25, "lon": 121, "elevationM": 0, '
    '"timeZone": "Mars/Olympus", "timeZoneManual": true}]}',
    onZoneReplaced: onZoneReplaced,
  );

  @override
  Future<void> save(SiteBook book) => inner.save(book);

  @override
  Future<String?> setAsideUnreadable() async => null;
}

void main() {
  test('load reads the saved book', () async {
    final SiteController c = SiteController(_SlowStore());
    expect(c.loaded, isFalse);
    await c.load();
    expect(c.loaded, isTrue);
    expect(c.value.selected?.id, 'saved');
    expect(c.setAsidePath, isNull);
  });

  test('unreadable data is set aside, not overwritten', () async {
    final _SlowStore store = _SlowStore()..unreadable = true;
    final SiteController c = SiteController(store);
    await c.load();
    expect(store.setAside, isTrue);
    expect(c.setAsidePath, contains('unreadable'));
    expect(c.value.sites, isEmpty);
    expect(c.loaded, isTrue);
  });

  test('a file that cannot be read is left alone and not written', () async {
    final _SlowStore store = _SlowStore()..locked = true;
    final SiteController c = SiteController(store);
    await c.load();
    expect(c.loaded, isTrue);
    expect(c.readFailed, isTrue);
    expect(store.setAside, isFalse);
    expect(c.value.sites, isEmpty);
    // Changes still show, but nothing goes to the store.
    await c.put(_site('a'));
    expect(c.value.sites, hasLength(1));
    expect(store.pending, isEmpty);
  });

  test('replaced time zones are listed until the site is saved', () async {
    final MemorySiteStore inner = MemorySiteStore();
    final SiteController c = SiteController(_ZoneStore(inner));
    await c.load();
    expect(c.replacedZones, <String, String>{'old': 'Mars/Olympus'});
    await c.put(c.value.byId('old')!.copyWith(name: 'checked'));
    expect(c.replacedZones, isEmpty);
    expect(inner.saves, 1);
  });

  test('session-only flag is kept for the page', () {
    expect(SiteController(MemorySiteStore()).sessionOnly, isFalse);
    expect(
      SiteController(MemorySiteStore(), sessionOnly: true).sessionOnly,
      isTrue,
    );
  });

  test('a new site goes in use; edits keep the selection', () async {
    final MemorySiteStore store = MemorySiteStore();
    final SiteController c = SiteController(store);
    await c.put(_site('a'));
    await c.put(_site('b'));
    expect(c.value.selectedId, 'b');
    await c.put(_site('a').copyWith(name: 'renamed'));
    expect(c.value.selectedId, 'b');
    expect(c.value.byId('a')?.name, 'renamed');
    await c.select('a');
    await c.remove('a');
    expect(c.value.selectedId, 'b');
    expect(store.saves, 5);
    expect(store.book.sites.map((ObservingSite s) => s.id), <String>['b']);
  });

  test('changes show at once and saves land in order', () async {
    final _SlowStore store = _SlowStore();
    final SiteController c = SiteController(store);
    final Future<void> first = c.put(_site('a'));
    final Future<void> second = c.put(_site('b'));
    // Visible before anything is written.
    expect(c.value.sites, hasLength(2));
    await pumpEventQueue();
    // The second save waits for the first.
    expect(store.pending, hasLength(1));
    store.pending[0].complete();
    await first;
    await pumpEventQueue();
    expect(store.pending, hasLength(2));
    store.pending[1].complete();
    await second;
    expect(store.written.map((SiteBook b) => b.sites.length), <int>[1, 2]);
  });

  test('a failed save is reported and does not block later saves', () async {
    final SiteController c = SiteController(_FailingStore());
    await expectLater(
      c.put(_site('a')),
      throwsA(isA<FileSystemLikeException>()),
    );
    // The in-memory book still has the change.
    expect(c.value.sites, hasLength(1));
    await expectLater(
      c.put(_site('b')),
      throwsA(isA<FileSystemLikeException>()),
    );
  });

  test('ids are unique', () {
    final SiteController c = SiteController(MemorySiteStore());
    final Set<String> ids = <String>{for (int i = 0; i < 1000; i++) c.newId()};
    expect(ids, hasLength(1000));
    expect(
      SiteController(MemorySiteStore(), newId: () => 'fixed').newId(),
      'fixed',
    );
  });
}
