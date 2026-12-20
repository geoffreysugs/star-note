import 'package:material_ui/material_ui.dart';

import '../../core/notify/notify.dart';
import '../../core/store/preference_store.dart';
import '../../core/weather/weather_models.dart';

/// Holds reminder rule settings, dismissed reminder IDs, and the latest
/// evaluated [ReminderSchedule].
///
/// The controller stays decoupled from network calls and platform notification
/// plugins so it can be unit/widget tested deterministically and reused by
/// T3.10 (Windows system notifications).
class ReminderController extends ChangeNotifier {
  ReminderController({
    PreferenceStore? preferences,
    this.sessionOnly = false,
    DateTime Function()? clock,
    ReminderRuleSettings initialSettings = const ReminderRuleSettings(),
    Set<String> initialDismissedIds = const <String>{},
  }) : _store = ReminderStore(preferences ?? MemoryPreferenceStore()),
       _clock = clock ?? DateTime.now,
       _settings = initialSettings,
       _dismissedIds = Set<String>.of(initialDismissedIds);

  final ReminderStore _store;
  final DateTime Function() _clock;

  /// True when persistence fell back to memory for this session.
  final bool sessionOnly;

  ReminderRuleSettings _settings;
  Set<String> _dismissedIds;
  ReminderEvaluationInput? _lastInput;
  List<ReminderItem> _items = const <ReminderItem>[];
  String? _forecastSiteKey;
  WeatherForecast? _currentForecast;
  WeatherForecast? _previousForecast;
  bool _loaded = false;
  bool _saveFailed = false;

  ReminderRuleSettings get settings => _settings;
  Set<String> get dismissedIds => Set<String>.unmodifiable(_dismissedIds);
  List<ReminderItem> get items => _items;
  String? get forecastSiteKey => _forecastSiteKey;
  WeatherForecast? get currentForecast => _currentForecast;
  WeatherForecast? get previousForecast => _previousForecast;
  bool get loaded => _loaded;
  bool get saveFailed => _saveFailed;

  /// Returns the previous forecast recorded for [siteKey], or `null` if none
  /// is available for that site.
  WeatherForecast? previousForecastFor(String siteKey) =>
      _forecastSiteKey == siteKey ? _previousForecast : null;

  ReminderSchedule get schedule =>
      ReminderEngine.partition(_items, _lastInput?.nowUtc ?? _clock().toUtc());

  int get activeCount => schedule.activeCount;

  Future<void> load() async {
    try {
      _settings = await _store.loadSettings();
      _dismissedIds = await _store.loadDismissedIds();
      _loaded = true;
      _saveFailed = false;
      _recompute();
    } on Object {
      _loaded = true;
    }
    notifyListeners();
  }

  /// Records a weather forecast for [siteKey] in memory so the
  /// weather-improving rule can compare consecutive forecasts.
  ///
  /// - When [siteKey] changes, the previous forecast is cleared.
  /// - For the same [siteKey], a forecast with a strictly newer
  ///   [WeatherForecast.fetchedAtUtc] rotates the current forecast into
  ///   [previousForecast] and becomes [currentForecast].
  void updateForecast(String siteKey, WeatherForecast forecast) {
    if (_forecastSiteKey != siteKey) {
      _forecastSiteKey = siteKey;
      _currentForecast = forecast;
      _previousForecast = null;
      return;
    }
    final WeatherForecast? current = _currentForecast;
    if (current == null) {
      _currentForecast = forecast;
      return;
    }
    if (forecast.fetchedAtUtc.isAfter(current.fetchedAtUtc)) {
      _previousForecast = current;
      _currentForecast = forecast;
    }
  }

  /// Evaluates rules against [input] and updates the displayed schedule.
  void evaluate(ReminderEvaluationInput input) {
    _lastInput = input;
    _recompute();
    notifyListeners();
  }

  Future<void> setClearNewMoonEnabled(bool enabled) =>
      _updateSettings(_settings.copyWith(clearNewMoonEnabled: enabled));

  Future<void> setEventStartingEnabled(bool enabled) =>
      _updateSettings(_settings.copyWith(eventStartingEnabled: enabled));

  Future<void> setWeatherImprovingEnabled(bool enabled) =>
      _updateSettings(_settings.copyWith(weatherImprovingEnabled: enabled));

  Future<void> dismiss(String reminderId) async {
    if (!_dismissedIds.add(reminderId)) {
      return;
    }
    _saveFailed = false;
    _recompute();
    notifyListeners();
    try {
      await _store.saveDismissedIds(_dismissedIds);
    } on Object {
      _saveFailed = true;
      notifyListeners();
    }
  }

  Future<void> restore(String reminderId) async {
    if (!_dismissedIds.remove(reminderId)) {
      return;
    }
    _saveFailed = false;
    _recompute();
    notifyListeners();
    try {
      await _store.saveDismissedIds(_dismissedIds);
    } on Object {
      _saveFailed = true;
      notifyListeners();
    }
  }

  Future<void> _updateSettings(ReminderRuleSettings next) async {
    if (next == _settings) {
      return;
    }
    _settings = next;
    _saveFailed = false;
    _recompute();
    notifyListeners();
    try {
      await _store.saveSettings(_settings);
    } on Object {
      _saveFailed = true;
      notifyListeners();
    }
  }

  void _recompute() {
    final ReminderEvaluationInput? input = _lastInput;
    if (input == null) {
      _items = const <ReminderItem>[];
      return;
    }
    _items = ReminderEngine.evaluate(
      input,
      _settings,
      dismissedIds: _dismissedIds,
    );
  }
}

/// Provides [ReminderController] down the widget tree.
class ReminderScope extends InheritedNotifier<ReminderController> {
  const ReminderScope({
    required ReminderController controller,
    required super.child,
    super.key,
  }) : super(notifier: controller);

  static ReminderController of(BuildContext context) {
    final ReminderController? controller = maybeOf(context);
    assert(controller != null, 'ReminderScope not found in widget tree');
    return controller!;
  }

  static ReminderController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ReminderScope>()?.notifier;

  /// Looks up [ReminderController] without registering a build dependency.
  static ReminderController? maybeRead(BuildContext context) =>
      context.getInheritedWidgetOfExactType<ReminderScope>()?.notifier;
}
