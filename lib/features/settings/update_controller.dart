import 'dart:io';

import 'package:material_ui/material_ui.dart';

import '../../core/update/app_version.dart';
import '../../core/update/external_link.dart';
import '../../core/update/update_checker.dart';
import '../../core/update/update_manifest.dart';
import '../../core/update/update_settings.dart';
import '../../core/update/update_store.dart';

/// Holds persisted update check preferences and current check state.
class UpdateController extends ChangeNotifier {
  UpdateController({
    UpdateStore? store,
    UpdateChecker? checker,
    ExternalLinkOpener? linkOpener,
    this.sessionOnly = false,
  }) : _store = store ?? MemoryUpdateStore(),
       _checker = checker ?? UpdateChecker(),
       linkOpener = linkOpener ?? const ExternalLinkOpener() {
    _result = _initialResult(_settings);
  }

  final UpdateStore _store;
  final UpdateChecker _checker;
  final ExternalLinkOpener linkOpener;

  /// True when no persistent storage folder was available.
  final bool sessionOnly;

  UpdateSettings _settings = const UpdateSettings();
  late UpdateCheckResult _result;
  bool _isChecking = false;
  bool _readFailed = false;
  bool _saveFailed = false;
  bool _startupChecked = false;
  bool _disposed = false;

  UpdateSettings get settings => _settings;
  UpdateCheckResult get result => _result;
  AppVersion get currentVersion => _checker.currentVersion;
  bool get isChecking => _isChecking;
  bool get readFailed => _readFailed;
  bool get saveFailed => _saveFailed;

  /// Whether the non-intrusive home update banner should be visible.
  bool get shouldShowBanner {
    final UpdateManifest? latest = _result.latest;
    if (!_result.hasUpdate || latest == null) {
      return false;
    }
    return _settings.dismissedVersion != latest.version.displayString;
  }

  UpdateCheckResult _initialResult(UpdateSettings s) {
    final UpdateManifest? cached = s.cachedLatest;
    if (cached != null && cached.version.isNewerThan(currentVersion)) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.updateAvailable,
        currentVersion: currentVersion,
        latest: cached,
        checkedAt: s.lastCheckedAt,
      );
    }
    return UpdateCheckResult(
      status: s.isConfigured
          ? UpdateCheckStatus.idle
          : UpdateCheckStatus.unconfigured,
      currentVersion: currentVersion,
      latest: cached,
      checkedAt: s.lastCheckedAt,
    );
  }

  /// Loads persisted settings from disk. Handles corrupt or unreadable files
  /// by moving them aside and falling back to defaults.
  Future<void> load() async {
    _readFailed = false;
    try {
      _settings = await _store.load();
    } on FormatException {
      _readFailed = true;
      try {
        await _store.setAsideUnreadable();
      } on FileSystemException {
        // Best effort only.
      }
      _settings = const UpdateSettings();
    } on FileSystemException {
      _readFailed = true;
      _settings = const UpdateSettings();
    }
    _result = _initialResult(_settings);
    _safeNotify();
  }

  /// Runs a silent, throttled startup check once per session.
  ///
  /// Does nothing when unconfigured, disabled, or within the throttle window.
  /// Network/server failures stay silent on startup.
  Future<UpdateCheckResult> checkOnStartup() async {
    if (_startupChecked) {
      return _result;
    }
    _startupChecked = true;
    return _runCheck(manual: false);
  }

  /// Runs a manual update check, bypassing throttling and surfacing errors.
  Future<UpdateCheckResult> checkNow() => _runCheck(manual: true);

  Future<UpdateCheckResult> _runCheck({required bool manual}) async {
    if (!_settings.isConfigured) {
      _result = UpdateCheckResult(
        status: UpdateCheckStatus.unconfigured,
        currentVersion: currentVersion,
        latest: _settings.cachedLatest,
        checkedAt: _settings.lastCheckedAt,
      );
      _safeNotify();
      return _result;
    }

    if (manual) {
      _isChecking = true;
      _safeNotify();
    }

    try {
      final UpdateCheckResult next = await _checker.check(
        settings: _settings,
        manual: manual,
      );

      if (_disposed) {
        return next;
      }

      _isChecking = false;

      if (next.status == UpdateCheckStatus.updateAvailable ||
          next.status == UpdateCheckStatus.upToDate) {
        _result = next;
        _settings = _settings.copyWith(
          lastCheckedAt: next.checkedAt,
          cachedLatest: next.latest,
        );
        await _persist();
      } else if (next.status == UpdateCheckStatus.offlineOrError) {
        if (manual) {
          _result = next;
        } else {
          // Silent degradation on automatic startup check: keep any known
          // cached update or stay idle without surfacing an error banner.
          _result = _initialResult(_settings);
        }
      } else if (next.status == UpdateCheckStatus.throttled) {
        _result = _initialResult(_settings);
      } else {
        _result = next;
      }

      return _result;
    } finally {
      _isChecking = false;
      _safeNotify();
    }
  }

  /// Dismisses the home banner for the currently announced remote version.
  Future<void> dismissCurrentUpdate() async {
    final UpdateManifest? latest = _result.latest;
    if (latest == null) {
      return;
    }
    _settings = _settings.copyWith(
      dismissedVersion: latest.version.displayString,
    );
    _safeNotify();
    await _persist();
  }

  /// Toggles automatic throttled startup checks.
  Future<void> setAutoCheckEnabled(bool enabled) async {
    if (_settings.autoCheckEnabled == enabled) {
      return;
    }
    _settings = _settings.copyWith(autoCheckEnabled: enabled);
    _safeNotify();
    await _persist();
  }

  /// Updates the configured HTTPS check URL.
  ///
  /// Passing `null` or a blank string clears the user-configured URL. Returns
  /// `false` without mutating state if a non-empty string is not a valid
  /// `https://` URL.
  Future<bool> setCheckUrl(String? rawUrl) async {
    final String trimmed = rawUrl?.trim() ?? '';
    if (trimmed.isEmpty) {
      _settings = _settings.copyWith(
        clearCheckUrl: true,
        clearCachedLatest: true,
        clearLastCheckedAt: true,
        clearDismissedVersion: true,
      );
      _result = _initialResult(_settings);
      _safeNotify();
      await _persist();
      return true;
    }
    final Uri? validated = UpdateUrlValidator.tryParseHttps(trimmed);
    if (validated == null) {
      return false;
    }
    final String normalized = validated.toString();
    final bool changed = normalized != _settings.checkUrl;
    _settings = _settings.copyWith(
      checkUrl: normalized,
      clearCachedLatest: changed,
      clearLastCheckedAt: changed,
      clearDismissedVersion: changed,
    );
    _result = _initialResult(_settings);
    _safeNotify();
    await _persist();
    return true;
  }

  /// Opens [uri] in the external browser after verifying it is `https://`.
  Future<bool> openDownloadLink(Uri uri) => linkOpener.openHttpsUrl(uri);

  Future<void> _persist() async {
    _saveFailed = false;
    try {
      await _store.save(_settings);
    } on FileSystemException {
      _saveFailed = true;
    }
    _safeNotify();
  }

  void _safeNotify() {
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

/// Exposes [UpdateController] to descendant screens.
class UpdateScope extends InheritedWidget {
  const UpdateScope({
    super.key,
    required this.controller,
    required super.child,
  });

  final UpdateController controller;

  static UpdateController of(BuildContext context) {
    final UpdateScope? scope = context
        .dependOnInheritedWidgetOfExactType<UpdateScope>();
    assert(scope != null, 'No UpdateScope found in widget tree');
    return scope!.controller;
  }

  static UpdateController? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<UpdateScope>()?.controller;

  @override
  bool updateShouldNotify(UpdateScope oldWidget) =>
      controller != oldWidget.controller;
}
