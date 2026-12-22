import 'dart:async' show unawaited;

import 'package:material_ui/material_ui.dart';

import '../../core/events/celestial_events.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/notify/notify.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../events/events_format.dart';
import '../location/site_controller.dart';
import '../shell/app_shell.dart';
import '../solar/solar_page.dart';
import 'reminder_controller.dart';

/// In-app reminder center displaying active, upcoming, and dismissed
/// reminders alongside local rule toggles.
class ReminderCenterPage extends StatelessWidget {
  const ReminderCenterPage({
    super.key,
    this.controller,
    this.now,
    this.onOpenSolar,
  });

  /// Optional injected controller for tests. Falls back to [ReminderScope].
  final ReminderController? controller;

  /// Optional pinned UTC time for deterministic widget tests.
  final DateTime? now;

  /// Optional callback invoked when the user taps the Solar page shortcut on
  /// a solar eclipse or planetary transit reminder.
  final VoidCallback? onOpenSolar;

  /// Builds a localized [NotificationPayload] for [item], always appending
  /// the solar eye-safety warning on solar eclipse and transit reminders.
  static NotificationPayload buildPayload(
    AppLocalizations l10n,
    ReminderItem item,
    ObservingSite? site,
  ) {
    final String title = _titleFor(l10n, item);
    final String? summary = _summaryFor(l10n, item, site);
    final bool isSolarSafety = item.event?.needsSolarSafety ?? false;
    final List<String> lines = <String>[
      ?summary,
      if (isSolarSafety) _safetyLine(l10n, item.event!),
    ];
    return NotificationPayload(
      id: item.id,
      title: title,
      body: lines.join('\n'),
      channelId: isSolarSafety
          ? NotificationPayload.solarSafetyChannelId
          : NotificationPayload.defaultChannelId,
      isSolarSafety: isSolarSafety,
    );
  }

  Future<void> _sendTest(
    BuildContext context,
    ReminderController ctrl,
    AppLocalizations l10n,
  ) async {
    final bool ok = await ctrl.sendTestNotification(
      title: l10n.remindersTestNotificationTitle,
      body: l10n.remindersTestNotificationBody,
    );
    if (!context.mounted) {
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? l10n.remindersTestNotificationSent
              : l10n.remindersTestNotificationFailed,
        ),
      ),
    );
  }

  void _openSolar(BuildContext context) {
    final VoidCallback? callback = onOpenSolar;
    if (callback != null) {
      callback();
      return;
    }
    final AppShellScope? shell = AppShellScope.maybeOf(context);
    if (shell != null) {
      shell.onSelectSection(AppSection.solar);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (BuildContext _) => const SolarPage()),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ReminderController ctrl = controller ?? ReminderScope.of(context);
    final ObservingSite? site = LocationScope.maybeOf(context)
        ?.sites
        .value
        .selected;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: Text(l10n.remindersTitle)),
      body: ListenableBuilder(
        listenable: ctrl,
        builder: (BuildContext context, Widget? _) {
          final ReminderRuleSettings rules = ctrl.settings;
          final ReminderSchedule schedule = ReminderEngine.partition(
            ctrl.items,
            now ?? DateTime.now().toUtc(),
          );
          final bool allEmpty =
              schedule.active.isEmpty &&
              schedule.upcoming.isEmpty &&
              schedule.dismissed.isEmpty;

          return Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 680),
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
                children: <Widget>[
                  if (ctrl.sessionOnly)
                    _Banner(
                      text: l10n.remindersSessionOnlyBanner,
                      color: p.signal,
                    ),
                  if (ctrl.saveFailed)
                    _Banner(
                      text: l10n.remindersSaveFailedBanner,
                      color: p.signal,
                    ),
                  if (site == null)
                    _Banner(text: l10n.remindersNoSiteNote, color: p.muted),
                  if (allEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        l10n.remindersEmpty,
                        style: text.bodyMedium?.copyWith(color: p.muted),
                      ),
                    ),
                  if (schedule.active.isNotEmpty) ...<Widget>[
                    _SectionHeading(
                      label: l10n.remindersSectionActive,
                      count: schedule.active.length,
                    ),
                    const SizedBox(height: 8),
                    for (final ReminderItem item in schedule.active)
                      _ReminderRow(
                        item: item,
                        site: site,
                        isActive: true,
                        onAction: () => unawaited(ctrl.dismiss(item.id)),
                        actionLabel: l10n.remindersDismissAction,
                        onOpenSolar: () => _openSolar(context),
                      ),
                    const SizedBox(height: 20),
                  ],
                  if (schedule.upcoming.isNotEmpty) ...<Widget>[
                    _SectionHeading(
                      label: l10n.remindersSectionUpcoming,
                      count: schedule.upcoming.length,
                    ),
                    const SizedBox(height: 8),
                    for (final ReminderItem item in schedule.upcoming)
                      _ReminderRow(
                        item: item,
                        site: site,
                        isActive: false,
                        onAction: () => unawaited(ctrl.dismiss(item.id)),
                        actionLabel: l10n.remindersDismissAction,
                        onOpenSolar: () => _openSolar(context),
                      ),
                    const SizedBox(height: 20),
                  ],
                  if (schedule.dismissed.isNotEmpty) ...<Widget>[
                    _SectionHeading(
                      label: l10n.remindersSectionDismissed,
                      count: schedule.dismissed.length,
                    ),
                    const SizedBox(height: 8),
                    for (final ReminderItem item in schedule.dismissed)
                      _ReminderRow(
                        item: item,
                        site: site,
                        isActive: false,
                        muted: true,
                        onAction: () => unawaited(ctrl.restore(item.id)),
                        actionLabel: l10n.remindersRestoreAction,
                        onOpenSolar: () => _openSolar(context),
                      ),
                    const SizedBox(height: 20),
                  ],
                  _SectionHeading(label: l10n.remindersSectionRules),
                  const SizedBox(height: 8),
                  _RuleSwitchRow(
                    key: const ValueKey<String>('reminder-rule-clear-new-moon'),
                    title: l10n.remindersRuleClearNewMoon,
                    subtitle: l10n.remindersRuleClearNewMoonHint(
                      _num(rules.clearNewMoonMaxCloudPct),
                      _num(rules.clearNewMoonMaxMoonIllumPct),
                    ),
                    value: rules.clearNewMoonEnabled,
                    onChanged: (bool v) =>
                        unawaited(ctrl.setClearNewMoonEnabled(v)),
                  ),
                  _RuleSwitchRow(
                    key: const ValueKey<String>('reminder-rule-event-starting'),
                    title: l10n.remindersRuleEventStarting,
                    subtitle: l10n.remindersRuleEventStartingHint(
                      _num(rules.eventLeadTime.inMinutes / 60),
                      _num(rules.eventLookahead.inHours / 24),
                    ),
                    value: rules.eventStartingEnabled,
                    onChanged: (bool v) =>
                        unawaited(ctrl.setEventStartingEnabled(v)),
                  ),
                  _RuleSwitchRow(
                    key: const ValueKey<String>(
                      'reminder-rule-weather-improving',
                    ),
                    title: l10n.remindersRuleWeatherImproving,
                    subtitle: l10n.remindersRuleWeatherImprovingHint(
                      _num(rules.weatherMinCloudDropPct),
                      _num(rules.weatherImprovingMaxCloudPct),
                    ),
                    value: rules.weatherImprovingEnabled,
                    onChanged: (bool v) =>
                        unawaited(ctrl.setWeatherImprovingEnabled(v)),
                  ),
                  const SizedBox(height: 20),
                  _SectionHeading(
                    label: l10n.remindersSectionSystemNotifications,
                  ),
                  const SizedBox(height: 8),
                  if (!ctrl.systemNotificationsSupported)
                    _Banner(
                      key: const ValueKey<String>(
                        'reminder-system-unsupported',
                      ),
                      text: l10n.remindersSystemUnsupported,
                      color: p.muted,
                    )
                  else ...<Widget>[
                    if (ctrl.notificationPermission ==
                        NotificationPermissionStatus.permanentlyDenied)
                      _Banner(
                        key: const ValueKey<String>(
                          'reminder-permission-blocked',
                        ),
                        text: l10n.remindersSystemPermissionPermanentlyDenied,
                        color: p.signal,
                      ),
                    _RuleSwitchRow(
                      key: const ValueKey<String>(
                        'reminder-system-notifications-switch',
                      ),
                      title: l10n.remindersSystemSwitchTitle,
                      subtitle: _permissionSubtitle(
                        l10n,
                        ctrl.notificationPermission,
                      ),
                      value: ctrl.systemNotificationsEnabled,
                      onChanged: (bool v) =>
                          unawaited(ctrl.setSystemNotificationsEnabled(v)),
                    ),
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Wrap(
                        spacing: 12,
                        runSpacing: 8,
                        children: <Widget>[
                          if (ctrl.notificationPermission ==
                              NotificationPermissionStatus.denied)
                            TextButton(
                              key: const ValueKey<String>(
                                'reminder-request-permission',
                              ),
                              onPressed: () => unawaited(
                                // Someone who grants it here wants the
                                // notifications, not just the permission.
                                ctrl.setSystemNotificationsEnabled(true),
                              ),
                              child: Text(
                                l10n.remindersRequestPermissionAction,
                              ),
                            ),
                          TextButton(
                            key: const ValueKey<String>('reminder-send-test'),
                            onPressed: () =>
                                unawaited(_sendTest(context, ctrl, l10n)),
                            child: Text(l10n.remindersSendTestAction),
                          ),
                        ],
                      ),
                    ),
                  ],
                  const SizedBox(height: 16),
                  Text(
                    l10n.remindersLocalOnlyNote,
                    style: text.labelMedium?.copyWith(color: p.muted),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _Banner extends StatelessWidget {
  const _Banner({required this.text, required this.color, super.key});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(
          top: BorderSide(color: p.rule),
          right: BorderSide(color: p.rule),
          bottom: BorderSide(color: p.rule),
          left: BorderSide(color: color, width: 2),
        ),
      ),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: p.text),
      ),
    );
  }
}

class _SectionHeading extends StatelessWidget {
  const _SectionHeading({required this.label, this.count});

  final String label;
  final int? count;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return Container(
      padding: const EdgeInsets.only(bottom: 6),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: text.titleMedium?.copyWith(color: p.text),
            ),
          ),
          if (count != null)
            Text(
              '$count',
              style: text.labelMedium?.copyWith(
                color: p.muted,
                fontFamily: 'IBM Plex Mono',
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
        ],
      ),
    );
  }
}

class _ReminderRow extends StatelessWidget {
  const _ReminderRow({
    required this.item,
    required this.site,
    required this.isActive,
    required this.actionLabel,
    required this.onAction,
    this.onOpenSolar,
    this.muted = false,
  });

  final ReminderItem item;
  final ObservingSite? site;
  final bool isActive;
  final bool muted;
  final String actionLabel;
  final VoidCallback onAction;
  final VoidCallback? onOpenSolar;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;

    final String title = _titleFor(l10n, item);
    final String? summary = _summaryFor(l10n, item, site);
    final String scheduled = l10n.remindersScheduledAt(
      _formatTime(item.scheduledAtUtc, site),
    );
    final bool isSolarEvent = item.event?.needsSolarSafety ?? false;

    return Container(
      key: ValueKey<String>('reminder-row-${item.id}'),
      padding: const EdgeInsets.symmetric(vertical: 12),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 3,
            height: 36,
            margin: const EdgeInsets.only(right: 12, top: 2),
            color: muted
                ? p.rule
                : isActive
                ? p.accent
                : p.muted,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: text.bodyLarge?.copyWith(
                    color: muted ? p.muted : p.text,
                  ),
                ),
                if (summary != null) ...<Widget>[
                  const SizedBox(height: 2),
                  Text(
                    summary,
                    style: text.bodyMedium?.copyWith(
                      color: p.muted,
                      fontFamily: 'IBM Plex Mono',
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
                if (isSolarEvent) ...<Widget>[
                  const SizedBox(height: 6),
                  Container(
                    key: ValueKey<String>('reminder-solar-safety-${item.id}'),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: p.surface,
                      border: Border(
                        top: BorderSide(color: p.rule),
                        right: BorderSide(color: p.rule),
                        bottom: BorderSide(color: p.rule),
                        left: BorderSide(color: p.signal, width: 2),
                      ),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          _safetyLine(l10n, item.event!),
                          style: text.labelMedium?.copyWith(color: p.signal),
                        ),
                        if (onOpenSolar != null &&
                            item.event!.kind.needsSolarSafety) ...<Widget>[
                          const SizedBox(height: 4),
                          TextButton(
                            key: ValueKey<String>(
                              'reminder-open-solar-${item.id}',
                            ),
                            style: TextButton.styleFrom(
                              padding: EdgeInsets.zero,
                              minimumSize: const Size(0, 32),
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                              alignment: Alignment.centerLeft,
                            ),
                            onPressed: onOpenSolar,
                            child: Text(l10n.remindersOpenSolarAction),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 4),
                Text(
                  scheduled,
                  style: text.labelMedium?.copyWith(
                    color: p.muted,
                    fontFamily: 'IBM Plex Mono',
                    fontFeatures: const <FontFeature>[
                      FontFeature.tabularFigures(),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TextButton(onPressed: onAction, child: Text(actionLabel)),
        ],
      ),
    );
  }
}

class _RuleSwitchRow extends StatelessWidget {
  const _RuleSwitchRow({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
    super.key,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    final TextTheme text = Theme.of(context).textTheme;
    return InkWell(
      // Keyboard and screen reader use the switch itself.
      canRequestFocus: false,
      excludeFromSemantics: true,
      onTap: () => onChanged(!value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: p.rule)),
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(title, style: text.bodyLarge?.copyWith(color: p.text)),
                  const SizedBox(height: 2),
                  Text(
                    subtitle,
                    style: text.labelMedium?.copyWith(
                      color: p.muted,
                      fontFamily: 'IBM Plex Mono',
                      fontFeatures: const <FontFeature>[
                        FontFeature.tabularFigures(),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }
}

String _permissionSubtitle(
  AppLocalizations l10n,
  NotificationPermissionStatus status,
) => switch (status) {
  NotificationPermissionStatus.granted => l10n.remindersSystemPermissionGranted,
  NotificationPermissionStatus.denied => l10n.remindersSystemPermissionDenied,
  NotificationPermissionStatus.permanentlyDenied =>
    l10n.remindersSystemPermissionPermanentlyDenied,
  NotificationPermissionStatus.unsupported => l10n.remindersSystemUnsupported,
};

String _titleFor(AppLocalizations l10n, ReminderItem item) =>
    switch (item.kind) {
      ReminderRuleKind.clearNewMoon =>
        item.isTomorrow
            ? l10n.remindersClearTomorrowTitle
            : l10n.remindersClearNewMoonTitle,
      ReminderRuleKind.weatherImproving => l10n.remindersWeatherImprovingTitle,
      ReminderRuleKind.eventStarting => _eventTitle(l10n, item.event),
    };

String _eventTitle(AppLocalizations l10n, UpcomingEventInput? event) {
  if (event == null) {
    return l10n.remindersEventOther;
  }
  switch (event.kind) {
    case ReminderEventKind.solarEclipse:
      final String kind = switch (event.eclipseKind) {
        'total' => l10n.remindersEclipseKindTotal,
        'annular' => l10n.remindersEclipseKindAnnular,
        'hybrid' => l10n.remindersEclipseKindHybrid,
        _ => l10n.remindersEclipseKindPartial,
      };
      return l10n.remindersEventSolarEclipse(kind);
    case ReminderEventKind.planetaryTransit:
      return event.transitBody == 'venus'
          ? l10n.remindersEventTransitVenus
          : l10n.remindersEventTransitMercury;
    case ReminderEventKind.satellitePass:
      return l10n.remindersEventStationPass(event.satelliteName ?? '');
    case ReminderEventKind.meteorShower:
    case ReminderEventKind.conjunction:
    case ReminderEventKind.opposition:
    case ReminderEventKind.elongation:
    case ReminderEventKind.occultation:
    case ReminderEventKind.lunarEclipse:
    case ReminderEventKind.other:
      final CelestialEventItem? item = event.celestial;
      if (item != null) {
        final String name = EventsFormat.title(
          item,
          l10n,
          Locale(l10n.localeName.split('_').first),
        );
        return event.kind == ReminderEventKind.meteorShower
            ? l10n.remindersEventMeteorPeak(name)
            : name;
      }
      return event.title?.trim().isNotEmpty == true
          ? event.title!.trim()
          : l10n.remindersEventOther;
  }
}

String? _summaryFor(
  AppLocalizations l10n,
  ReminderItem item,
  ObservingSite? site,
) {
  switch (item.kind) {
    case ReminderRuleKind.clearNewMoon:
      final String Function(String, String, String) summary = item.isTomorrow
          ? l10n.remindersClearTomorrowSummary
          : l10n.remindersClearNewMoonSummary;
      return summary(
        _num(item.cloudPct ?? 0),
        _num(item.moonIllumPct ?? 0),
        (item.clearHours ?? 0).toStringAsFixed(1),
      );
    case ReminderRuleKind.weatherImproving:
      return l10n.remindersWeatherImprovingSummary(
        _num(item.previousCloudPct ?? 0),
        _num(item.cloudPct ?? 0),
      );
    case ReminderRuleKind.eventStarting:
      final DateTime? start = item.windowStartUtc;
      if (start == null) {
        return null;
      }
      final double? elevation = item.event?.maxElevationDeg;
      return elevation == null
          ? l10n.remindersEventStartsAt(_formatTime(start, site))
          : l10n.remindersEventPassSummary(
              _formatTime(start, site),
              elevation.round().toString(),
            );
  }
}

String _safetyLine(AppLocalizations l10n, UpcomingEventInput event) =>
    event.kind.needsSolarSafety
    ? l10n.remindersSolarSafetyLine
    : l10n.eventsSunSafetyWarning;

String _formatTime(DateTime utc, ObservingSite? site) {
  final DateTime u = utc.toUtc();
  if (site == null || !TimeZoneRules.isKnown(site.timeZoneId)) {
    final String y = u.year.toString().padLeft(4, '0');
    final String m = u.month.toString().padLeft(2, '0');
    final String d = u.day.toString().padLeft(2, '0');
    final String hh = u.hour.toString().padLeft(2, '0');
    final String mm = u.minute.toString().padLeft(2, '0');
    return '$y-$m-$d $hh:$mm UTC';
  }
  final DateTime local = u.add(TimeZoneRules.offsetAt(site.timeZoneId, u));
  final String m = local.month.toString().padLeft(2, '0');
  final String d = local.day.toString().padLeft(2, '0');
  final String hh = local.hour.toString().padLeft(2, '0');
  final String mm = local.minute.toString().padLeft(2, '0');
  return '$m-$d $hh:$mm';
}

String _num(double value) {
  final double rounded = (value * 10).round() / 10;
  return rounded == rounded.roundToDouble()
      ? rounded.round().toString()
      : rounded.toStringAsFixed(1);
}
