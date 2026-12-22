import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/equipment/equipment_profile.dart';
import '../../core/geo/observing_site.dart';
import '../../core/journal/journal.dart';
import '../../core/plan/tonight_plan.dart';
import '../../core/solar/solar_day.dart';
import '../../core/solar/solar_safety.dart';
import '../../core/spectrum/spectrum_plan.dart';
import '../../core/weather/weather_models.dart';
import 'journal_media.dart';

/// Holds every active journal entry in memory (newest first) and writes
/// changes through a [JournalStore].
///
/// A personal journal holds at most a few thousand rows, so filtering for the
/// list, calendar and the Tonight check marks is done in memory.
class JournalController extends ChangeNotifier {
  JournalController({
    JournalStore? store,
    this.media,
    JournalPhotoPicker? picker,
    this._newId,
    DateTime Function()? clock,
    MoonStateProvider? moonProvider,
    this.sessionOnly = false,
    this.cachedForecast,
  }) : store = store ?? MemoryJournalStore(),
       picker = picker ?? const NativeJournalPhotoPicker(),
       _clock = clock ?? DateTime.now,
       _moonProvider = moonProvider ?? MoonState.at;

  final JournalStore store;

  /// Where photos are copied; `null` when the app has no private folder, in
  /// which case photos cannot be attached.
  final JournalMediaStore? media;
  final JournalPhotoPicker picker;

  /// True when entries are kept only until the app closes.
  final bool sessionOnly;

  /// The weather forecast already stored on this device for a location, if
  /// any. Never goes to the network.
  final Future<WeatherForecast?> Function(
    double latitudeDeg,
    double longitudeDeg,
  )?
  cachedForecast;

  final String Function()? _newId;
  final DateTime Function() _clock;
  final MoonStateProvider _moonProvider;
  int _counter = 0;
  bool _disposed = false;

  List<JournalEntry> _entries = const <JournalEntry>[];
  final Set<String> _quickLogging = <String>{};
  bool _loaded = false;
  bool _loadFailed = false;
  bool _saveFailed = false;

  /// Active entries, newest observation first.
  List<JournalEntry> get entries => _entries;
  bool get loaded => _loaded;

  /// True when [load] could not read the journal; the list is empty and
  /// nothing has been overwritten.
  bool get loadFailed => _loadFailed;

  /// True when the last [save] or [delete] did not reach the store.
  bool get saveFailed => _saveFailed;

  /// Whether photos can be attached on this device.
  bool get canAttachPhotos => media != null;

  DateTime get nowUtc => _clock().toUtc();

  Future<void> load() async {
    try {
      _entries = await store.query();
      _loadFailed = false;
    } on Object catch (e) {
      debugPrint('Journal not loaded: $e');
      _entries = const <JournalEntry>[];
      _loadFailed = true;
    }
    _loaded = true;
    _notify();
  }

  /// A fresh id for a new entry or photo (`[A-Za-z0-9_-]` only).
  String newId() {
    final String Function()? f = _newId;
    if (f != null) {
      return f();
    }
    _counter++;
    return 'j-${_clock().microsecondsSinceEpoch.toRadixString(36)}'
        '-${_counter.toRadixString(36)}';
  }

  JournalEntry? byId(String id) {
    for (final JournalEntry e in _entries) {
      if (e.id == id) {
        return e;
      }
    }
    return null;
  }

  /// Entries matching [query] (limit/offset honoured), from memory.
  List<JournalEntry> query(JournalQuery query) {
    final List<JournalEntry> matched = <JournalEntry>[
      for (final JournalEntry e in _entries)
        if (query.matches(e)) e,
    ]..sort(query.compare);
    final Iterable<JournalEntry> sliced = matched.skip(query.offset);
    return (query.limit == null ? sliced : sliced.take(query.limit!)).toList(
      growable: false,
    );
  }

  static String _logKey(String targetId, LocalDate date) =>
      '${targetId.toLowerCase()}|${date.iso}';

  /// Whether a [quickLog] write for [targetId] on [date] is currently in
  /// flight.
  bool isLogging(String targetId, LocalDate date) =>
      _quickLogging.contains(_logKey(targetId, date));

  /// The newest entry for [targetId] on observing night [date], if any; with
  /// [kind], only entries of that session type.
  JournalEntry? entryForTarget(
    String targetId,
    LocalDate date, {
    JournalObservationKind? kind,
  }) {
    final String id = targetId.toLowerCase();
    for (final JournalEntry e in _entries) {
      if (e.observingDate == date &&
          e.target.id.toLowerCase() == id &&
          (kind == null || e.target.observationKind == kind)) {
        return e;
      }
    }
    return null;
  }

  /// Target ids logged on observing night [date].
  Set<String> loggedTargetIds(LocalDate date) => <String>{
    for (final JournalEntry e in _entries)
      if (e.observingDate == date) e.target.id,
  };

  /// Entry count per observing night in the given calendar month.
  Map<LocalDate, int> countsForMonth(int year, int month) {
    final Map<LocalDate, int> counts = <LocalDate, int>{};
    for (final JournalEntry e in _entries) {
      final LocalDate d = e.observingDate;
      if (d.year == year && d.month == month) {
        counts[d] = (counts[d] ?? 0) + 1;
      }
    }
    return counts;
  }

  /// Number of distinct targets across all entries.
  int get distinctTargetCount =>
      <String>{for (final JournalEntry e in _entries) e.target.id.toLowerCase()}
          .length;

  /// When a one-tap log from the Tonight list should be stamped: now while
  /// the plan's night is in progress, otherwise the target's planned time
  /// (logging an earlier night afterwards, or planning ahead).
  DateTime quickLogTime(TonightPlan plan, PlannedTarget target) {
    final DateTime now = nowUtc;
    final DateTime start = plan.viewport.start.toUtc();
    final DateTime end = plan.viewport.end.toUtc();
    if (!now.isBefore(start) && !now.isAfter(end)) {
      return now;
    }
    return target.effectiveTime.toUtc();
  }

  /// Builds and saves an entry for [target] with site, equipment, Moon,
  /// weather and sky brightness filled in. Returns the saved entry, the
  /// existing entry if already logged on [plan.eveningDate], or `null` when
  /// a write for the same target and night is already in flight or the store
  /// failed.
  Future<JournalEntry?> quickLog({
    required TonightPlan plan,
    required PlannedTarget target,
    EquipmentProfile? equipment,
    WeatherForecast? weatherForecast,
  }) async {
    final JournalEntry? existing = entryForTarget(
      target.candidate.id,
      plan.eveningDate,
    );
    if (existing != null) {
      return existing;
    }
    return _logOnce(target.candidate.id, plan.eveningDate, () async {
      final DateTime at = quickLogTime(plan, target);
      // Exact Moon at the logged instant; if the ephemeris cannot give a valid
      // sample the builder falls back to the plan's night summary.
      MoonState? moon;
      try {
        final MoonState sample = _moonProvider(
          at,
          JournalSiteSnapshot.fromSite(plan.site).observer,
        );
        JournalMoonSnapshot.fromMoonState(sample);
        moon = sample;
      } on Object catch (e) {
        debugPrint('Moon state at log time unavailable: $e');
      }
      // The entry belongs to the night the user is looking at, even when "now"
      // is past the 06:00 cutoff but still before sunrise at high latitude.
      return JournalEntryBuilder.fromTonightTarget(
        id: newId(),
        plan: plan,
        target: target,
        observedAtUtc: at,
        equipment: equipment,
        weatherForecast: weatherForecast,
        moonState: moon,
      ).copyWith(observingDate: plan.eveningDate);
    });
  }

  /// Whether the Sun of [window] can have been observed yet: not during polar
  /// night, and not before sunrise on the current day or a later one.
  bool canLogSolar(SolarDayWindow window) =>
      window.daylight != SolarDaylight.polarNight &&
      !nowUtc.isBefore(window.sunrise ?? window.start);

  /// Records a solar observation on [date]: stamped now while the Sun is up in
  /// [window], otherwise at that day's solar noon. Refused (`null`) unless
  /// [safety] passes the solar safety gate. Returns the existing solar entry
  /// when [date] already has one.
  Future<JournalEntry?> logSolar({
    required ObservingSite site,
    required SolarDayWindow window,
    required LocalDate date,
    required SolarSafetyAssessment safety,
    EquipmentProfile? equipment,
  }) async {
    if (!safety.allowsTelescopeRecommendations || !canLogSolar(window)) {
      return null;
    }
    final JournalTarget sun = JournalEntryBuilder.sunTarget();
    final JournalEntry? existing = entryForTarget(
      sun.id,
      date,
      kind: JournalObservationKind.solar,
    );
    if (existing != null) {
      return existing;
    }
    return _logOnce(sun.id, date, () async {
      final DateTime now = nowUtc;
      final bool sunUp =
          !now.isBefore(window.sunrise ?? window.start) &&
          !now.isAfter(window.sunset ?? window.end);
      final DateTime at = sunUp ? now : window.solarNoon.time.toUtc();
      final JournalSiteSnapshot place = JournalSiteSnapshot.fromSite(site);
      return JournalEntryBuilder.fromSolar(
        id: newId(),
        site: site,
        date: date,
        observedAtUtc: at,
        moonState: _moonProvider(at, place.observer),
        equipment: equipment,
        weatherForecast: await _forecastFor(site, at),
      );
    });
  }

  /// Records a spectroscopic observation of [item]: stamped now during the
  /// night of [plan], otherwise at the target's best time. Returns the
  /// existing spectrum entry when that night already has one.
  Future<JournalEntry?> logSpectrum({
    required SpectrumPlan plan,
    required PlannedSpectrumTarget item,
    EquipmentProfile? equipment,
  }) async {
    final JournalEntry? existing = entryForTarget(
      item.target.id,
      plan.eveningDate,
      kind: JournalObservationKind.spectrum,
    );
    if (existing != null) {
      return existing;
    }
    return _logOnce(item.target.id, plan.eveningDate, () async {
      final DateTime now = nowUtc;
      final bool tonight =
          !now.isBefore(plan.viewport.start.toUtc()) &&
          !now.isAfter(plan.viewport.end.toUtc());
      final DateTime at = tonight ? now : item.bestTime.toUtc();
      return JournalEntryBuilder.fromSpectrumTarget(
        id: newId(),
        plan: plan,
        item: item,
        observedAtUtc: at,
        moonState: _moonProvider(
          at,
          JournalSiteSnapshot.fromSite(plan.site).observer,
        ),
        equipment: equipment,
        weatherForecast: await _forecastFor(plan.site, at),
      );
    });
  }

  /// The stored forecast for [site], only if it was fetched within a day of
  /// [atUtc]; an older one says little about the sky that was observed.
  Future<WeatherForecast?> _forecastFor(
    ObservingSite site,
    DateTime atUtc,
  ) async {
    try {
      final WeatherForecast? forecast = await cachedForecast?.call(
        site.latitudeDeg,
        site.longitudeDeg,
      );
      if (forecast == null ||
          atUtc.difference(forecast.fetchedAtUtc).abs() >
              const Duration(days: 1)) {
        return null;
      }
      return forecast;
    } on Object catch (e) {
      debugPrint('Stored forecast not read: $e');
      return null;
    }
  }

  /// Builds and saves one entry, ignoring repeat calls for the same target and
  /// date while the first is still in flight.
  Future<JournalEntry?> _logOnce(
    String targetId,
    LocalDate date,
    Future<JournalEntry> Function() build,
  ) async {
    final String key = _logKey(targetId, date);
    if (!_quickLogging.add(key)) {
      return null;
    }
    _notify();
    try {
      final JournalEntry entry = await build();
      final bool ok = await save(entry);
      return ok ? entry : null;
    } on Object catch (e) {
      debugPrint('Journal entry not built: $e');
      return null;
    } finally {
      _quickLogging.remove(key);
      _notify();
    }
  }

  /// Saves [entry]. Photos owned by the previous version and no longer
  /// attached are deleted from the app folder. Returns `false` on failure.
  Future<bool> save(JournalEntry entry) async {
    final JournalEntry? previous = byId(entry.id);
    try {
      await store.save(entry);
    } on Object catch (e) {
      debugPrint('Journal entry not saved: $e');
      _saveFailed = true;
      _notify();
      return false;
    }
    _saveFailed = false;
    final List<JournalEntry> next = <JournalEntry>[
      for (final JournalEntry e in _entries)
        if (e.id != entry.id) e,
      entry,
    ]..sort(const JournalQuery().compare);
    _entries = List<JournalEntry>.unmodifiable(next);
    if (previous != null) {
      final Set<String> kept = <String>{
        for (final JournalAttachment a in entry.attachments) a.localPath,
      };
      await discardMedia(<String>[
        for (final JournalAttachment a in previous.attachments)
          if (!kept.contains(a.localPath)) a.localPath,
      ]);
    }
    _notify();
    return true;
  }

  /// Soft-deletes the entry and removes its photos from the app folder.
  Future<bool> delete(String id) async {
    final JournalEntry? previous = byId(id);
    try {
      await store.delete(id);
    } on Object catch (e) {
      debugPrint('Journal entry not deleted: $e');
      _saveFailed = true;
      _notify();
      return false;
    }
    _saveFailed = false;
    _entries = List<JournalEntry>.unmodifiable(<JournalEntry>[
      for (final JournalEntry e in _entries)
        if (e.id != id) e,
    ]);
    if (previous != null) {
      await discardMedia(<String>[
        for (final JournalAttachment a in previous.attachments) a.localPath,
      ]);
    }
    _notify();
    return true;
  }

  /// Saves a drawing made in the app as a sketch attachment. Throws
  /// [JournalMediaException] on failure.
  Future<JournalAttachment> saveDrawing(Uint8List png) async {
    final JournalMediaStore? store = media;
    if (store == null) {
      throw const JournalMediaException(JournalMediaError.unavailable);
    }
    final String id = newId();
    return JournalAttachment(
      id: id,
      kind: JournalAttachmentKind.sketch,
      localPath: await store.savePng(png, id: id),
      capturedAtUtc: nowUtc,
    );
  }

  /// Lets the user pick a photo and copies it into the app folder. Returns
  /// the attachment to add to an entry, or `null` when cancelled. Throws
  /// [JournalMediaException] on failure.
  Future<JournalAttachment?> pickPhoto({
    String? pickerTitle,
    String? filterLabel,
    JournalAttachmentKind kind = JournalAttachmentKind.photo,
  }) async {
    final JournalMediaStore? store = media;
    if (store == null) {
      throw const JournalMediaException(JournalMediaError.unavailable);
    }
    final PickedImage? picked = await picker.pickImage(
      title: pickerTitle,
      filterLabel: filterLabel,
    );
    if (picked == null) {
      return null;
    }
    try {
      final String id = newId();
      final String localPath = await store.importPhoto(picked.path, id: id);
      return JournalAttachment(
        id: id,
        kind: kind,
        localPath: localPath,
        capturedAtUtc: nowUtc,
      );
    } finally {
      if (picked.temporary) {
        await JournalMediaStore.deleteTemporaryPick(picked.path);
      }
    }
  }

  /// Deletes app-owned photo files (e.g. photos added in an editor that was
  /// then discarded). Paths outside the media folder are ignored.
  Future<void> discardMedia(Iterable<String> localPaths) async {
    final JournalMediaStore? store = media;
    if (store == null) {
      return;
    }
    for (final String path in localPaths) {
      await store.deleteOwned(path);
    }
  }

  void _notify() {
    if (!_disposed) {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

/// Makes [JournalController] available to pages below it.
class JournalScope extends InheritedWidget {
  const JournalScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final JournalController controller;

  static JournalController of(BuildContext context) {
    final JournalScope? scope = context
        .dependOnInheritedWidgetOfExactType<JournalScope>();
    assert(scope != null, 'No JournalScope above this widget');
    return scope!.controller;
  }

  static JournalController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JournalScope>()?.controller;

  @override
  bool updateShouldNotify(JournalScope oldWidget) =>
      controller != oldWidget.controller;
}
