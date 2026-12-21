// Platform-agnostic system notification interface and test doubles.
//
// Platform implementations live in dedicated files (T3.10b Android native
// channel, T3.10 Windows notifications). Core logic depends only on this
// abstraction so scheduling and deduplication stay pure and testable.

/// Current OS permission state for posting system notifications.
enum NotificationPermissionStatus {
  /// Notifications may be posted by the app.
  granted,

  /// Permission has not been granted yet, or was temporarily denied.
  denied,

  /// The user blocked notifications in OS settings; app prompts cannot override.
  permanentlyDenied,

  /// This platform does not have an active notification backend wired up.
  unsupported;

  static NotificationPermissionStatus? tryParse(String? raw) {
    if (raw == null) {
      return null;
    }
    for (final NotificationPermissionStatus value in values) {
      if (value.name == raw) {
        return value;
      }
    }
    return null;
  }
}

/// Immutable payload passed to a [SystemNotificationDispatcher].
class NotificationPayload {
  const NotificationPayload({
    required this.id,
    required this.title,
    required this.body,
    this.channelId = defaultChannelId,
    this.isSolarSafety = false,
  });

  factory NotificationPayload.fromJson(Object? json) {
    if (json is! Map<String, Object?>) {
      throw const FormatException('notification payload is not an object');
    }
    final Object? id = json['id'];
    final Object? title = json['title'];
    final Object? body = json['body'];
    if (id is! String || id.isEmpty || title is! String || body is! String) {
      throw const FormatException('notification payload missing fields');
    }
    final Object? channelId = json['channelId'];
    final Object? isSolarSafety = json['isSolarSafety'];
    return NotificationPayload(
      id: id,
      title: title,
      body: body,
      channelId: channelId is String && channelId.isNotEmpty
          ? channelId
          : defaultChannelId,
      isSolarSafety: isSolarSafety is bool && isSolarSafety,
    );
  }

  static const String defaultChannelId = 'starnote_reminders';

  /// Dedicated high-importance channel for daytime solar safety reminders.
  static const String solarSafetyChannelId = 'starnote_solar_safety';

  /// Stable identifier matching [ReminderItem.id] or a dedicated test ID.
  final String id;

  /// Localized notification heading.
  final String title;

  /// Localized notification body text.
  final String body;

  /// Logical notification channel/category identifier.
  final String channelId;

  /// True when the notification concerns solar observation safety.
  final bool isSolarSafety;

  Map<String, Object?> toJson() => <String, Object?>{
    'id': id,
    'title': title,
    'body': body,
    'channelId': channelId,
    'isSolarSafety': isSolarSafety,
  };

  @override
  bool operator ==(Object other) =>
      other is NotificationPayload &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.channelId == channelId &&
      other.isSolarSafety == isSolarSafety;

  @override
  int get hashCode => Object.hash(id, title, body, channelId, isSolarSafety);

  @override
  String toString() =>
      'NotificationPayload(id: $id, channelId: $channelId, '
      'isSolarSafety: $isSolarSafety)';
}

/// Abstract bridge to the operating system's notification center.
abstract interface class SystemNotificationDispatcher {
  /// Whether this platform backend can display notifications.
  bool get isSupported;

  /// Queries the current permission state without prompting the user.
  Future<NotificationPermissionStatus> checkPermission();

  /// Requests permission from the user if supported and not yet decided.
  Future<NotificationPermissionStatus> requestPermission();

  /// Posts [payload] to the OS notification center. Returns `true` if accepted.
  Future<bool> show(NotificationPayload payload);

  /// Cancels any active notification matching [id].
  Future<void> cancel(String id);

  /// Cancels all notifications posted by this app.
  Future<void> cancelAll();
}

/// Graceful no-op dispatcher used on platforms without a wired backend.
class UnsupportedNotificationDispatcher
    implements SystemNotificationDispatcher {
  const UnsupportedNotificationDispatcher();

  @override
  bool get isSupported => false;

  @override
  Future<NotificationPermissionStatus> checkPermission() async =>
      NotificationPermissionStatus.unsupported;

  @override
  Future<NotificationPermissionStatus> requestPermission() async =>
      NotificationPermissionStatus.unsupported;

  @override
  Future<bool> show(NotificationPayload payload) async => false;

  @override
  Future<void> cancel(String id) async {}

  @override
  Future<void> cancelAll() async {}
}

/// In-memory [SystemNotificationDispatcher] for deterministic tests.
class MemoryNotificationDispatcher implements SystemNotificationDispatcher {
  MemoryNotificationDispatcher({
    this.isSupported = true,
    this.permission = NotificationPermissionStatus.granted,
    this.requestResult,
    this.shouldFailShow = false,
    this.throwOnShow = false,
  });

  @override
  bool isSupported;

  NotificationPermissionStatus permission;

  /// Optional override returned by [requestPermission]. When null, returns
  /// [permission] unchanged.
  NotificationPermissionStatus? requestResult;

  /// When true, [show] returns `false` without recording the payload.
  bool shouldFailShow;

  /// When true, [show] throws a [StateError] to exercise error handling.
  bool throwOnShow;

  final List<NotificationPayload> shown = <NotificationPayload>[];
  final List<String> cancelledIds = <String>[];
  int cancelAllCalls = 0;
  int requestCalls = 0;

  @override
  Future<NotificationPermissionStatus> checkPermission() async =>
      isSupported ? permission : NotificationPermissionStatus.unsupported;

  @override
  Future<NotificationPermissionStatus> requestPermission() async {
    if (!isSupported) {
      return NotificationPermissionStatus.unsupported;
    }
    requestCalls++;
    final NotificationPermissionStatus next = requestResult ?? permission;
    permission = next;
    return next;
  }

  @override
  Future<bool> show(NotificationPayload payload) async {
    if (!isSupported || permission != NotificationPermissionStatus.granted) {
      return false;
    }
    if (throwOnShow) {
      throw StateError('simulated notification failure');
    }
    if (shouldFailShow) {
      return false;
    }
    shown.add(payload);
    return true;
  }

  @override
  Future<void> cancel(String id) async {
    cancelledIds.add(id);
  }

  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    shown.clear();
  }
}
