import 'package:material_ui/material_ui.dart';

import '../../core/geo/observing_site.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'site_controller.dart';
import 'site_editor_page.dart';

/// Saved observing locations. Tapping a row puts it in use and goes back.
class LocationsPage extends StatelessWidget {
  const LocationsPage({super.key, this.now});

  /// Instant used for the UTC offsets shown; defaults to the current time.
  final DateTime? now;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.locationsTitle),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (BuildContext _) => const SiteEditorPage(),
              ),
            ),
            child: Text(l10n.locationsAdd),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 680),
          child: ListenableBuilder(
            listenable: sites,
            builder: (BuildContext context, Widget? _) {
              final SiteBook book = sites.value;
              final String? setAside = sites.setAsidePath;
              final Set<String> fromGrid = sites.replacedFromGrid;
              final List<String> updatedFromCoordinates = <String>[
                for (final ObservingSite s in book.sites)
                  if (fromGrid.contains(s.id))
                    l10n.locationsZoneUpdatedEntry(s.name, s.timeZoneId),
              ];
              final List<String> fallbackOnly = <String>[
                for (final ObservingSite s in book.sites)
                  if (sites.replacedZones.containsKey(s.id) &&
                      !fromGrid.contains(s.id))
                    s.name,
              ];
              return ListView(
                padding: const EdgeInsets.only(bottom: 32),
                children: <Widget>[
                  if (sites.sessionOnly)
                    _Note(text: l10n.locationsSessionOnly, warning: true),
                  if (sites.readFailed)
                    _Note(text: l10n.locationsReadFailed, warning: true),
                  if (setAside != null)
                    _Note(
                      text: l10n.locationsSetAside(setAside),
                      warning: true,
                    ),
                  if (updatedFromCoordinates.isNotEmpty)
                    _Note(
                      text: l10n.locationsZoneReplacedFromCoordinates(
                        updatedFromCoordinates.join(l10n.listSeparator),
                      ),
                      warning: true,
                    ),
                  if (fallbackOnly.isNotEmpty)
                    _Note(
                      text: l10n.locationsZoneReplaced(
                        fallbackOnly.join(l10n.listSeparator),
                      ),
                      warning: true,
                    ),
                  if (sites.loaded && book.sites.isEmpty)
                    _Note(text: l10n.locationsEmpty),
                  for (final ObservingSite s in book.sites)
                    _SiteRow(
                      site: s,
                      inUse: s.id == book.selectedId,
                      now: (now ?? DateTime.now()).toUtc(),
                      onSelect: () async {
                        final NavigatorState nav = Navigator.of(context);
                        final ScaffoldMessengerState messenger =
                            ScaffoldMessenger.of(context);
                        try {
                          await sites.select(s.id);
                        } on Exception {
                          messenger.showSnackBar(
                            SnackBar(content: Text(l10n.locationsSaveFailed)),
                          );
                        }
                        if (nav.canPop()) {
                          nav.pop();
                        }
                      },
                      onEdit: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (BuildContext _) => SiteEditorPage(site: s),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note({required this.text, this.warning = false});

  final String text;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final Palette p = StarNoteTheme.of(context).palette;
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Text(
        text,
        style: Theme.of(context).textTheme.bodyMedium
            ?.copyWith(color: warning ? p.signal : p.muted),
      ),
    );
  }
}

/// One location as a catalogue entry: name, then coordinates and the clock
/// it keeps, in figures.
class _SiteRow extends StatelessWidget {
  const _SiteRow({
    required this.site,
    required this.inUse,
    required this.now,
    required this.onSelect,
    required this.onEdit,
  });

  final ObservingSite site;
  final bool inUse;
  final DateTime now;
  final VoidCallback onSelect;
  final VoidCallback onEdit;

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Duration offset = TimeZoneRules.offsetAt(site.timeZoneId, now);

    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(color: p.rule),
          // The in-use site is marked by a brass rule down its left edge.
          left: BorderSide(
            color: inUse ? p.accent : Colors.transparent,
            width: 3,
          ),
        ),
      ),
      child: Semantics(
        selected: inUse,
        button: true,
        child: InkWell(
          onTap: onSelect,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(13, 12, 8, 12),
            child: Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Wrap(
                        crossAxisAlignment: WrapCrossAlignment.end,
                        spacing: 8,
                        children: <Widget>[
                          Text(site.name, style: text.titleMedium),
                          if (inUse)
                            Text(
                              l10n.locationsInUse,
                              style: text.labelMedium?.copyWith(
                                color: p.accent,
                              ),
                            ),
                          if (site.hasHorizon)
                            Text(
                              l10n.siteHorizonTag(
                                site.horizon!.maxObstructionDeg.round(),
                              ),
                              style: sn.figures(size: 11, muted: true),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        '${SkyFormat.latitude(site.latitudeDeg)}  '
                        '${SkyFormat.longitude(site.longitudeDeg)}  '
                        '${SkyFormat.elevation(site.elevationM)}',
                        style: sn.figures(size: 12, muted: true),
                      ),
                      Text(
                        '${site.timeZoneId}  ${SkyFormat.utcOffset(offset)}',
                        style: sn.figures(size: 12, muted: true),
                      ),
                    ],
                  ),
                ),
                TextButton(onPressed: onEdit, child: Text(l10n.locationsEdit)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
