import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/notify/notify.dart';
import '../../core/store/preference_store.dart';
import '../../core/weather/weather_models.dart';

/// Holds reminder rule settings, dismissed reminder IDs, and the latest
/// evaluated [ReminderSchedule].
///
/// The controller stays decoupled from network calls and platform notification
/// plugins so it can be unit/widget tested deterministically and reused by
/// T3.10b (Android) and T3.10 (Windows) system notification backends.
class ReminderController extends ChangeNotifier {
  ReminderController({
    PreferenceStore? preferences,
    SystemNotificationDispatcher? notificationDispatcher,
    this.sessionOnly = false,
    DateTime Function()? clock,
    ReminderRuleSettings initialSettings = const ReminderRuleSettings(),
    Set<String> initialDismissedIds = const <String>{},
  }) : _store = ReminderStore(preferences ?? MemoryPreferenceStore()),
       _dispatcher =
           notificationDispatcher ?? const UnsupportedNotificationDispatcher(),
       _clock = clock ?? DateTime.now,
       _settings = initialSettings,
       _dismissedIds = Set<String>.of(initialDismissedIds) {
    _bridge = ReminderNotificationBridge(
      dispatcher: _dispatcher,
      store: _store,
    );
    _notificationPermission = _dispatcher.isSupported
        ? NotificationPermissionStatus.denied
        : NotificationPermissionStatus.unsupported;
  }

  /// Stable notification ID used for user-triggered test notifications.
  static const String testNotificationId = 'starnote-test-notification';

  final ReminderStore _store;
  final SystemNotificationDispatcher _dispatcher;
  late final ReminderNotificationBridge _bridge;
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
  bool _forecastUnsaved = false;
  NotificationPermissionStatus _notificationPermission =
      NotificationPermissionStatus.unsupported;
  NotificationDispatchResult? _lastDispatchResult;
  Future<NotificationDispatchResult>? _inFlightDispatch;
  bool _loaded = false;
  bool _saveFailed = false;
  bool _disposed = false;

  ReminderRuleSettings get settings => _settings;
  Set<String> get dismissedIds => Set<String>.unmodifiable(_dismissedIds);
  Set<String> get deliveredIds => _bridge.deliveredIds;
  List<ReminderItem> get items => _items;
  String? get forecastSiteKey => _forecastSiteKey;
  WeatherForecast? get currentForecast => _currentForecast;
  WeatherForecast? get previousForecast => _previousForecast;
  bool get systemNotificationsSupported => _dispatcher.isSupported;
  bool get systemNotificationsEnabled => _settings.systemNotificationsEnabled;
  NotificationPermissionStatus get notificationPermission =>
      _notificationPermission;
  NotificationDispatchResult? get lastDispatchResult => _lastDispatchResult;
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
      await _bridge.load();
      await _refreshPermission();
      _loaded = true;
      _saveFailed = false;
      _recompute();
    } on Object {
      _loaded = true;
    }
    notifyListeners();
  }

  /// Refreshes OS notification permission status without prompting the user.
  Future<NotificationPermissionStatus> checkNotificationPermission() async {
    await _refreshPermission();
    notifyListeners();
    return _notificationPermission;
  }

  /// Prompts the user for OS notification permission when supported.
  Future<NotificationPermissionStatus> requestNotificationPermission() async {
    if (!_dispatcher.isSupported) {
      _notificationPermission = NotificationPermissionStatus.unsupported;
      notifyListeners();
      return _notificationPermission;
    }
    try {
      _notificationPermission = await _dispatcher.requestPermission();
    } on Object {
      _notificationPermission = NotificationPermissionStatus.denied;
    }
    notifyListeners();
    return _notificationPermission;
  }

  /// Enables or disables system notifications, requesting permission when
  /// enabling on a supported platform.
  ///
  /// Returns `true` if the resulting state matches [enabled].
  Future<bool> setSystemNotificationsEnabled(bool enabled) async {
    if (!enabled) {
      await _updateSettings(
        _settings.copyWith(systemNotificationsEnabled: false),
      );
      return true;
    }
    if (!_dispatcher.isSupported) {
      _notificationPermission = NotificationPermissionStatus.unsupported;
      notifyListeners();
      return false;
    }
    NotificationPermissionStatus permission = await _dispatcher
        .checkPermission();
    if (permission == NotificationPermissionStatus.denied) {
      permission = await _dispatcher.requestPermission();
    }
    _notificationPermission = permission;
    if (permission != NotificationPermissionStatus.granted) {
      notifyListeners();
      return false;
    }
    await _updateSettings(_settings.copyWith(systemNotificationsEnabled: true));
    return true;
  }

  /// Whether the system notification for [id] has already been posted.
  bool isDelivered(String id) => _bridge.isDelivered(id);

  /// See [ReminderNotificationBridge.markDelivered].
  Future<void> markDelivered(Iterable<String> ids) =>
      _bridge.markDelivered(ids);

  /// Dispatches due, non-dismissed, not-yet-delivered reminders through the
  /// configured [SystemNotificationDispatcher].
  ///
  /// Concurrent calls while a dispatch pass is already in flight share the
  /// active future so the same reminder is never shown twice before delivered
  /// IDs are persisted.
  Future<NotificationDispatchResult> dispatchDueNotifications({
    required NotificationPayloadBuilder payloadBuilder,
    DateTime? nowUtc,
  }) {
    final Future<NotificationDispatchResult>? active = _inFlightDispatch;
    if (active != null) {
      return active;
    }
    final Future<NotificationDispatchResult> future = _runDispatch(
      payloadBuilder: payloadBuilder,
      nowUtc: nowUtc,
    );
    _inFlightDispatch = future;
    return future;
  }

  Future<NotificationDispatchResult> _runDispatch({
    required NotificationPayloadBuilder payloadBuilder,
    DateTime? nowUtc,
  }) async {
    try {
      final NotificationDispatchResult result = await _bridge.dispatchDue(
        items: _items,
        nowUtc: nowUtc ?? _lastInput?.nowUtc ?? _clock().toUtc(),
        payloadBuilder: payloadBuilder,
        enabled: _settings.systemNotificationsEnabled,
      );
      _lastDispatchResult = result;
      _notificationPermission = result.permission;
      if (!_disposed) {
        notifyListeners();
      }
      return result;
    } finally {
      _inFlightDispatch = null;
    }
  }

  /// Posts a one-off test notification if supported and permitted.
  Future<bool> sendTestNotification({
    required String title,
    required String body,
  }) async {
    if (!_dispatcher.isSupported) {
      _notificationPermission = NotificationPermissionStatus.unsupported;
      notifyListeners();
      return false;
    }
    await _refreshPermission();
    if (_notificationPermission != NotificationPermissionStatus.granted) {
      notifyListeners();
      return false;
    }
    try {
      return await _dispatcher.show(
        NotificationPayload(id: testNotificationId, title: title, body: body),
      );
    } on Object {
      return false;
    }
  }

  Future<void> _refreshPermission() async {
    if (!_dispatcher.isSupported) {
      _notificationPermission = NotificationPermissionStatus.unsupported;
      return;
    }
    try {
      _notificationPermission = await _dispatcher.checkPermission();
    } on Object {
      _notificationPermission = NotificationPermissionStatus.denied;
    }
  }

  /// Takes over the stored forecasts of [siteKey] when they are newer than
  /// what is in memory, so a restart, or the Android background job, compares
  /// with the forecast the rules really saw last.
  Future<void> restoreForecast(String siteKey) async {
    final ReminderForecasts? stored;
    try {
      stored = await _store.loadForecasts(siteKey);
    } on Object {
      return;
    }
    if (stored == null) {
      return;
    }
    final WeatherForecast? current = _forecastSiteKey == siteKey
        ? _currentForecast
        : null;
    if (current == null ||
        stored.current.fetchedAtUtc.isAfter(current.fetchedAtUtc)) {
      _forecastSiteKey = siteKey;
      _currentForecast = stored.current;
      _previousForecast = stored.previous;
      _forecastUnsaved = false;
    }
  }

  /// Stores the forecasts the last evaluation used.
  Future<void> saveForecast() async {
    final String? siteKey = _forecastSiteKey;
    final WeatherForecast? current = _currentForecast;
    if (!_forecastUnsaved || siteKey == null || current == null) {
      return;
    }
    try {
      await _store.saveForecasts(siteKey, (
        current: current,
        previous: _previousForecast,
      ));
      _forecastUnsaved = false;
    } on Object {
      _saveFailed = true;
      notifyListeners();
    }
  }

  /// Picks up notifications the background job has sent since [load].
  Future<void> reloadDelivered() async {
    try {
      await _bridge.load();
    } on Object {
      // The IDs already in memory still apply.
    }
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
      _forecastUnsaved = true;
      return;
    }
    final WeatherForecast? current = _currentForecast;
    if (current == null) {
      _currentForecast = forecast;
      _forecastUnsaved = true;
      return;
    }
    if (forecast.fetchedAtUtc.isAfter(current.fetchedAtUtc)) {
      _previousForecast = current;
      _currentForecast = forecast;
      _forecastUnsaved = true;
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
    unawaited(_bridge.cancelForReminder(reminderId));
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

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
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
