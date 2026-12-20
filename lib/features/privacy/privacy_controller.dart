import 'package:material_ui/material_ui.dart';

import '../../core/privacy/privacy.dart';
import '../../core/store/preference_store.dart';

/// Manages privacy preferences (coordinate fuzzing for sync and sharing) and
/// locally imported shared observing lists.
class PrivacyController extends ChangeNotifier {
  PrivacyController({
    PreferenceStore? preferences,
    this.sessionOnly = false,
    DateTime Function()? clock,
    PrivacySettings initialSettings = const PrivacySettings(),
    this.onSyncPrecisionTightened,
  }) : _settingsStore = PrivacySettingsStore(
         preferences ?? MemoryPreferenceStore(),
       ),
       _sharedListStore = SharedListStore(
         preferences ?? MemoryPreferenceStore(),
       ),
       _clock = clock ?? DateTime.now,
       _settings = initialSettings;

  final PrivacySettingsStore _settingsStore;
  final SharedListStore _sharedListStore;
  final DateTime Function() _clock;

  /// Optional hook invoked when [PrivacySettings.effectiveSyncPrecision]
  /// becomes strictly coarser (more private), so already-synced sites and
  /// journal entries can be re-queued for upload at the new precision.
  final Future<void> Function()? onSyncPrecisionTightened;

  /// True when persistence fell back to memory for this session.
  final bool sessionOnly;

  PrivacySettings _settings;
  List<ImportedSharedList> _importedLists = const <ImportedSharedList>[];
  bool _loaded = false;
  bool _saveFailed = false;
  int _idCounter = 0;

  PrivacySettings get settings => _settings;

  List<ImportedSharedList> get importedLists => _importedLists;

  bool get loaded => _loaded;

  bool get saveFailed => _saveFailed;

  /// Live [PrivacySyncTransform] wired to this controller's current settings.
  PrivacySyncTransform get syncTransform =>
      PrivacySyncTransform(readSettings: () => _settings);

  Future<void> load() async {
    try {
      _settings = await _settingsStore.load();
      _importedLists = List<ImportedSharedList>.unmodifiable(
        await _sharedListStore.loadAll(),
      );
      _loaded = true;
      _saveFailed = false;
    } on Object {
      _loaded = true;
    }
    notifyListeners();
  }

  Future<void> setFuzzSyncCoordinates(bool enabled) =>
      _updateSettings(_settings.copyWith(fuzzSyncCoordinates: enabled));

  Future<void> setSyncCoordinatePrecision(CoordinatePrecision precision) =>
      _updateSettings(_settings.copyWith(syncCoordinatePrecision: precision));

  Future<void> setShareLocationPrivacy(ShareLocationPrivacy privacy) =>
      _updateSettings(_settings.copyWith(shareLocationPrivacy: privacy));

  Future<void> _updateSettings(PrivacySettings next) async {
    if (next == _settings) {
      return;
    }
    final CoordinatePrecision previousPrecision =
        _settings.effectiveSyncPrecision;
    final CoordinatePrecision nextPrecision = next.effectiveSyncPrecision;
    _settings = next;
    _saveFailed = false;
    notifyListeners();
    try {
      await _settingsStore.save(_settings);
    } on Object {
      _saveFailed = true;
      notifyListeners();
    }
    if (nextPrecision.isCoarserThan(previousPrecision) &&
        onSyncPrecisionTightened != null) {
      try {
        await onSyncPrecisionTightened!();
      } on Object {
        // Best-effort requeue; updated privacy settings remain saved.
      }
    }
  }

  /// Stores a newly imported [SharedObservingList] at the top of the list.
  Future<ImportedSharedList> importList(
    SharedObservingList list, {
    String? sourceName,
  }) async {
    final DateTime nowUtc = _clock().toUtc();
    _idCounter++;
    final ImportedSharedList entry = ImportedSharedList(
      id: 'sl-${nowUtc.millisecondsSinceEpoch}-$_idCounter',
      importedAtUtc: nowUtc,
      sourceName: sourceName,
      list: list,
    );
    _importedLists = List<ImportedSharedList>.unmodifiable(<ImportedSharedList>[
      entry,
      ..._importedLists,
    ]);
    _saveFailed = false;
    notifyListeners();
    try {
      await _sharedListStore.saveAll(_importedLists);
    } on Object {
      _saveFailed = true;
      notifyListeners();
    }
    return entry;
  }

  /// Removes a previously imported list by [id].
  Future<void> removeImportedList(String id) async {
    final List<ImportedSharedList> next = <ImportedSharedList>[
      for (final ImportedSharedList item in _importedLists)
        if (item.id != id) item,
    ];
    if (next.length == _importedLists.length) {
      return;
    }
    _importedLists = List<ImportedSharedList>.unmodifiable(next);
    _saveFailed = false;
    notifyListeners();
    try {
      await _sharedListStore.saveAll(_importedLists);
    } on Object {
      _saveFailed = true;
      notifyListeners();
    }
  }
}

/// Exposes [PrivacyController] to descendant widgets.
class PrivacyScope extends InheritedNotifier<PrivacyController> {
  const PrivacyScope({
    required PrivacyController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static PrivacyController of(BuildContext context) {
    final PrivacyScope? scope = context
        .dependOnInheritedWidgetOfExactType<PrivacyScope>();
    assert(scope != null, 'No PrivacyScope in widget tree');
    return scope!.notifier!;
  }

  static PrivacyController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<PrivacyScope>()?.notifier;
}
