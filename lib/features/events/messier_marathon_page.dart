import 'dart:async' show unawaited;

import 'package:flutter/foundation.dart' show compute;
import 'package:material_ui/material_ui.dart';

import '../../core/astro/night.dart';
import '../../core/astro/types.dart';
import '../../core/data/catalog_database.dart';
import '../../core/events/messier_order.dart';
import '../../core/geo/horizon_profile.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../core/journal/achievements.dart';
import '../../core/journal/journal_entry.dart';
import '../../core/plan/tonight_plan.dart' show LocalDate;
import '../../l10n/generated/app_localizations.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import '../journal/journal_controller.dart';
import '../location/site_controller.dart';
import 'events_format.dart';
import 'messier_marathon.dart';

/// One Messier object as the order list shows it.
typedef MessierInfo = ({
  MessierTarget target,
  String? englishName,
  String? chineseName,
});

typedef MessierCatalogLoader = Future<List<MessierInfo>> Function();

typedef MessierPlanner = Future<MessierOrder> Function(
  MessierOrderRequest request,
);

/// Everything the planner needs, sendable to another isolate.
class MessierOrderRequest {
  const MessierOrderRequest({
    required this.observer,
    required this.noonUtc,
    required this.targets,
    this.horizon,
  });

  final Observer observer;

  /// Local noon of the evening's date.
  final DateTime noonUtc;
  final List<MessierTarget> targets;
  final HorizonProfile? horizon;

  MessierOrder run() => MessierOrder.compute(
    observer,
    NightWindow.compute(observer, noonUtc),
    targets,
    horizon: horizon,
  );
}

MessierOrder _run(MessierOrderRequest request) => request.run();

Future<MessierOrder> _planOnIsolate(MessierOrderRequest request) =>
    compute(_run, request);

Future<List<MessierInfo>> _loadCatalog() async {
  final CatalogDatabase db = await CatalogDatabase.openAsset();
  try {
    final List<MessierInfo> out = <MessierInfo>[];
    for (int n = 1; n <= 110; n++) {
      final DsoRow? row = await db.messierObject(n);
      if (row != null) {
        out.add((
          target: (number: n, raHours: row.ra / 15.0, decDeg: row.dec),
          englishName: row.names?.firstOrNull,
          chineseName: row.zh,
        ));
      }
    }
    return out;
  } finally {
    await db.close();
  }
}

/// The observing order of the 110 Messier objects for the selected site and
/// one night, ticked from the journal.
class MessierMarathonPage extends StatefulWidget {
  const MessierMarathonPage({super.key, this.now, this.loader, this.planner});

  final DateTime? now;
  final MessierCatalogLoader? loader;
  final MessierPlanner? planner;

  @override
  State<MessierMarathonPage> createState() => _MessierMarathonPageState();
}

class _MessierMarathonPageState extends State<MessierMarathonPage> {
  SiteController? _sites;
  LocalDate? _date;
  String? _key;
  MessierOrder? _order;
  Map<int, MessierInfo> _info = const <int, MessierInfo>{};
  bool _failed = false;
  late final Future<List<MessierInfo>> _catalog =
      (widget.loader ?? _loadCatalog)();

  DateTime get _nowUtc => (widget.now ?? DateTime.now()).toUtc();

  static String _zone(ObservingSite site) =>
      TimeZoneRules.isKnown(site.timeZoneId) ? site.timeZoneId : 'Etc/UTC';

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final SiteController next = LocationScope.of(context).sites;
    if (!identical(_sites, next)) {
      _sites?.removeListener(_load);
      _sites = next..addListener(_load);
    }
    _load();
  }

  @override
  void dispose() {
    _sites?.removeListener(_load);
    super.dispose();
  }

  void _setDate(LocalDate date) {
    _date = date;
    _load();
  }

  void _load() {
    final ObservingSite? site = _sites?.value.selected;
    if (site == null) {
      setState(() {
        _order = null;
        _key = null;
      });
      return;
    }
    final LocalDate date = _date ??= LocalDate.forObservingInstant(
      _nowUtc,
      _zone(site),
    );
    final String key = <Object>[
      site.latitudeDeg,
      site.longitudeDeg,
      site.elevationM,
      site.timeZoneId,
      site.horizon.hashCode,
      date.iso,
    ].join('|');
    if (key == _key) {
      return;
    }
    setState(() {
      _key = key;
      _order = null;
      _failed = false;
    });
    unawaited(_compute(key, site, date));
  }

  Future<void> _compute(String key, ObservingSite site, LocalDate date) async {
    try {
      final List<MessierInfo> catalog = await _catalog;
      final MessierOrder order = await (widget.planner ?? _planOnIsolate)(
        MessierOrderRequest(
          observer: Observer(
            latitudeDeg: site.latitudeDeg,
            longitudeDeg: site.longitudeDeg,
            elevationM: site.elevationM,
          ),
          noonUtc: TimeZoneRules.localToUtc(
            _zone(site),
            date.year,
            date.month,
            date.day,
            12,
          ),
          targets: <MessierTarget>[
            for (final MessierInfo m in catalog) m.target,
          ],
          horizon: site.horizon,
        ),
      );
      if (mounted && key == _key) {
        setState(() {
          _info = <int, MessierInfo>{
            for (final MessierInfo m in catalog) m.target.number: m,
          };
          _order = order;
        });
      }
    } on Object catch (e) {
      debugPrint('Messier order failed: $e');
      if (mounted && key == _key) {
        setState(() => _failed = true);
      }
    }
  }

  Future<void> _pickDate(LocalDate date) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: DateTime(date.year, date.month, date.day),
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
    );
    if (picked != null && mounted) {
      _setDate(LocalDate(picked.year, picked.month, picked.day));
    }
  }

  static LocalDate _shift(LocalDate date, int days) {
    final DateTime d = DateTime.utc(date.year, date.month, date.day + days);
    return LocalDate(d.year, d.month, d.day);
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final JournalController? journal = JournalScope.maybeOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l10n.marathonOrderTitle)),
      body: ListenableBuilder(
        listenable: Listenable.merge(<Listenable>[?journal]),
        builder: (BuildContext context, Widget? _) => _body(context, journal),
      ),
    );
  }

  Widget _body(BuildContext context, JournalController? journal) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final ObservingSite? site = _sites?.value.selected;
    final LocalDate? date = _date;
    if (site == null || date == null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(l10n.eventsNoSiteBody, style: text.bodyMedium),
        ),
      );
    }

    // Logged on this night, and logged on any night.
    final Set<int> tonight = <int>{};
    final Set<int> ever = <int>{};
    for (final JournalEntry e in journal?.entries ?? const <JournalEntry>[]) {
      final int? m = AchievementMatcher.messierNumber(e.target);
      if (m != null) {
        ever.add(m);
        if (e.observingDate == date) {
          tonight.add(m);
        }
      }
    }

    final MessierOrder? order = _order;
    final List<MessierOrderEntry> entries =
        order?.entries ?? const <MessierOrderEntry>[];
    final int visible = order?.visibleCount ?? 0;
    final MessierMarathonStatus status = MessierMarathonStatus.evaluate(
      date,
      latitudeDeg: site.latitudeDeg,
    );
    String clock(DateTime t) => EventsFormat.localClock(t, site.timeZoneId);

    final List<Widget> header = <Widget>[
      Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          IconButton(
            key: const ValueKey<String>('marathon-prev-day'),
            tooltip: l10n.marathonOrderPreviousDay,
            onPressed: () => _setDate(_shift(date, -1)),
            icon: const Icon(Icons.chevron_left),
          ),
          TextButton(
            key: const ValueKey<String>('marathon-date'),
            onPressed: () => unawaited(_pickDate(date)),
            child: Text(date.iso, style: sn.figures(size: 17)),
          ),
          IconButton(
            key: const ValueKey<String>('marathon-next-day'),
            tooltip: l10n.marathonOrderNextDay,
            onPressed: () => _setDate(_shift(date, 1)),
            icon: const Icon(Icons.chevron_right),
          ),
        ],
      ),
      Text(site.name, style: text.bodyMedium?.copyWith(color: p.muted)),
      if (status.phase != MessierMarathonPhase.primeWindow)
        Align(
          alignment: AlignmentDirectional.centerStart,
          child: TextButton(
            key: const ValueKey<String>('marathon-next-window'),
            onPressed: () => _setDate(status.nextWindowStart),
            child: Text(
              l10n.marathonOrderUseWindow(status.nextWindowStart.iso),
            ),
          ),
        ),
      if (order != null) ...<Widget>[
        const SizedBox(height: 4),
        Text(
          order.darkStartUtc == null || order.darkEndUtc == null
              ? l10n.marathonOrderNoDark
              : l10n.marathonOrderDark(
                  clock(order.darkStartUtc!),
                  clock(order.darkEndUtc!),
                ),
          style: sn.figures(size: 13).copyWith(color: p.text),
        ),
        Text(
          l10n.marathonOrderCounts(visible, entries.length, tonight.length),
          key: const ValueKey<String>('marathon-counts'),
          style: sn.figures(size: 13).copyWith(color: p.accent),
        ),
        const SizedBox(height: 4),
        Text(
          l10n.marathonOrderHow,
          style: text.bodySmall?.copyWith(color: p.muted),
        ),
      ] else
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 24),
          child: Text(
            _failed ? l10n.eventsLoadFailed : l10n.eventsLoading,
            style: text.bodyMedium?.copyWith(
              color: _failed ? p.signal : p.muted,
            ),
          ),
        ),
      const SizedBox(height: 8),
    ];

    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView.builder(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          itemCount: header.length + entries.length,
          itemBuilder: (BuildContext context, int index) {
            if (index < header.length) {
              return header[index];
            }
            final int i = index - header.length;
            final Widget row = _row(context, site, entries[i], tonight, ever);
            // The first object that cannot be seen starts the second part.
            if (i != visible) {
              return row;
            }
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Padding(
                  padding: const EdgeInsets.only(top: 20, bottom: 6),
                  child: Text(
                    l10n.marathonOrderHidden,
                    style: text.titleMedium,
                  ),
                ),
                row,
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    ObservingSite site,
    MessierOrderEntry e,
    Set<int> tonight,
    Set<int> ever,
  ) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final MessierInfo? info = _info[e.number];
    final bool zh = Localizations.localeOf(context).languageCode == 'zh';
    final String? name = zh
        ? info?.chineseName ?? info?.englishName
        : info?.englishName;
    final bool done = tonight.contains(e.number);
    String clock(DateTime t) => EventsFormat.localClock(t, site.timeZoneId);

    final List<String> notes = <String>[
      // A window of one sample has no length: the time alone says it.
      if (e.isVisible)
        e.fromUtc == e.untilUtc
            ? clock(e.fromUtc!)
            : l10n.marathonOrderWindow(clock(e.fromUtc!), clock(e.untilUtc!)),
      if (e.visibility == MessierVisibility.twilight)
        l10n.marathonOrderTwilight,
      if (e.isShortWindow) l10n.marathonOrderShort,
      if (e.visibility == MessierVisibility.latitude)
        l10n.marathonOrderLatitude,
      if (e.visibility == MessierVisibility.notTonight)
        l10n.marathonOrderNotTonight,
      if (!done && ever.contains(e.number)) l10n.marathonOrderSeenBefore,
    ];

    return Container(
      key: ValueKey<String>('marathon-row-${e.number}'),
      padding: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: p.rule)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 28,
            child: done
                ? Icon(
                    Icons.check,
                    size: 18,
                    color: p.accent,
                    semanticLabel: l10n.marathonOrderLogged,
                  )
                : null,
          ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  children: <Widget>[
                    Text(
                      name == null ? 'M${e.number}' : 'M${e.number}  $name',
                      style: text.bodyLarge?.copyWith(
                        color: e.isVisible ? p.text : p.muted,
                      ),
                    ),
                    if (e.isVisible)
                      Text(
                        clock(e.suggestedUtc!),
                        style: sn.figures(size: 14).copyWith(color: p.accent),
                      ),
                  ],
                ),
                Text(
                  notes.join(' · '),
                  style: sn.figures(size: 12).copyWith(color: p.muted),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
