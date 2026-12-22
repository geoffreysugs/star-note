import 'package:material_ui/material_ui.dart';

import '../../core/equipment/equipment_profile.dart';
import '../../core/equipment/equipment_store.dart';

/// Holds the [EquipmentBook] for the app and writes every change to an
/// [EquipmentStore].
class EquipmentController extends ValueNotifier<EquipmentBook> {
  EquipmentController(this.store, {this._newId, this.sessionOnly = false})
    : super(EquipmentBook());

  final EquipmentStore store;
  final String Function()? _newId;
  int _counter = 0;

  /// True when changes are kept only until the app closes.
  final bool sessionOnly;

  /// False until [load] has finished.
  bool get loaded => _loaded;
  bool _loaded = false;

  /// Where unreadable saved data was moved by [load], if that happened.
  String? get setAsidePath => _setAsidePath;
  String? _setAsidePath;

  /// True when [load] could not read the saved data at all (locked file, no
  /// permission). The file is left untouched and nothing is written over it
  /// for the rest of this run.
  bool get readFailed => _readFailed;
  bool _readFailed = false;

  Future<void>? _pending;

  /// Reads the saved book. Never throws: damaged data is moved aside (never
  /// deleted) and the app starts with an empty book; unreadable data is left
  /// untouched and kept in memory only.
  Future<void> load() async {
    try {
      value = await store.load();
    } on FormatException {
      try {
        _setAsidePath = await store.setAsideUnreadable();
      } on Object {
        _readFailed = true;
      }
      value = EquipmentBook();
    } on Object {
      _readFailed = true;
      value = EquipmentBook();
    }
    _loaded = true;
    notifyListeners();
  }

  /// A fresh id for a new equipment profile.
  String newId() {
    final String Function()? f = _newId;
    if (f != null) {
      return f();
    }
    _counter++;
    return 'eq-${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}'
        '-${_counter.toRadixString(36)}';
  }

  /// Adds or replaces [profile]; a new profile becomes the one in use.
  Future<void> put(EquipmentProfile profile) {
    final bool isNew = value.byId(profile.id) == null;
    return _commit(value.put(profile, select: isNew));
  }

  Future<void> remove(String id) => _commit(value.remove(id));

  Future<void> select(String id) => _commit(value.select(id));

  Future<void> setExperienceLevel(ExperienceLevel level) =>
      _commit(value.withExperienceLevel(level));

  /// Records that the first launch has happened, without other changes.
  Future<void> markSetupCompleted() => _commit(value.withSetupCompleted());

  /// Persists the final state of the setup wizard in a single write.
  Future<void> completeSetup({
    required ExperienceLevel experienceLevel,
    EquipmentProfile? profile,
  }) {
    EquipmentBook next = value
        .withExperienceLevel(experienceLevel)
        .withSetupCompleted();
    if (profile != null) {
      next = next.put(profile, select: true);
    }
    return _commit(next);
  }

  Future<void> _commit(EquipmentBook next) {
    value = next;
    if (_readFailed) {
      return Future<void>.value();
    }
    final Future<void>? previous = _pending;
    final Future<void> write = previous == null
        ? store.save(next)
        : previous.then((_) => store.save(next));
    late final Future<void> settled;
    settled = write.catchError((Object _) {}).whenComplete(() {
      if (identical(_pending, settled)) {
        _pending = null;
      }
    });
    _pending = settled;
    return write;
  }
}

/// Makes [EquipmentController] available to pages below it.
class EquipmentScope extends InheritedWidget {
  const EquipmentScope({
    super.key,
    required this.equipment,
    required super.child,
  });

  final EquipmentController equipment;

  static EquipmentController of(BuildContext context) {
    final EquipmentScope? scope = context
        .dependOnInheritedWidgetOfExactType<EquipmentScope>();
    assert(scope != null, 'No EquipmentScope above this widget');
    return scope!.equipment;
  }

  @override
  bool updateShouldNotify(EquipmentScope oldWidget) =>
      equipment != oldWidget.equipment;
}
