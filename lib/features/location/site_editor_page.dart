import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../core/geo/coordinate_input.dart';
import '../../core/geo/map_tiles.dart';
import '../../core/geo/observing_site.dart';
import '../../core/geo/place_search.dart';
import '../../core/geo/time_zone_grid.dart';
import '../../core/geo/time_zone_rules.dart';
import '../../l10n/generated/app_localizations.dart';
import '../../ui/format/sky_format.dart';
import '../../ui/theme/app_theme.dart';
import '../../ui/theme/palette.dart';
import 'map_picker_page.dart';
import 'place_search_page.dart';
import 'site_controller.dart';

/// Fields of the editor, for error placement and test keys.
enum SiteField { name, latitude, longitude, elevation, timeZone }

/// Adds a location, or edits / deletes [site].
class SiteEditorPage extends StatefulWidget {
  const SiteEditorPage({super.key, this.site, this.now});

  final ObservingSite? site;

  /// Instant used for the UTC offset shown; defaults to the current time.
  final DateTime? now;

  @override
  State<SiteEditorPage> createState() => _SiteEditorPageState();
}

class _SiteEditorPageState extends State<SiteEditorPage> {
  late final TextEditingController _name;
  late final TextEditingController _lat;
  late final TextEditingController _lon;
  late final TextEditingController _elev;
  late final TextEditingController _zone;
  late bool _manual;

  TimeZoneGrid? _grid;
  bool _gridRequested = false;

  /// Errors are only shown after the first save attempt, then kept live.
  bool _showErrors = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final ObservingSite? s = widget.site;
    _name = TextEditingController(text: s?.name ?? '');
    _lat = TextEditingController(
      text: s == null ? '' : CoordinateInput.plain(s.latitudeDeg),
    );
    _lon = TextEditingController(
      text: s == null ? '' : CoordinateInput.plain(s.longitudeDeg),
    );
    _elev = TextEditingController(
      text: s == null ? '' : s.elevationM.round().toString(),
    );
    _zone = TextEditingController(text: s?.timeZoneId ?? '');
    _manual = s?.timeZoneManual ?? false;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_gridRequested) {
      _gridRequested = true;
      unawaited(
        LocationScope.of(context).timeZones.grid.then((TimeZoneGrid g) {
          if (mounted) {
            setState(() => _grid = g);
          }
        }),
      );
    }
  }

  @override
  void dispose() {
    for (final TextEditingController c in <TextEditingController>[
      _name,
      _lat,
      _lon,
      _elev,
      _zone,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  double? get _latValue => CoordinateInput.latitude(_lat.text);
  double? get _lonValue => CoordinateInput.longitude(_lon.text);

  /// Zone found from the coordinates, or null until both are readable and
  /// the grid is loaded.
  String? get _autoZone {
    final TimeZoneGrid? g = _grid;
    final double? lat = _latValue;
    final double? lon = _lonValue;
    if (g == null || lat == null || lon == null) {
      return null;
    }
    return g.zoneAt(latitudeDeg: lat, longitudeDeg: lon);
  }

  String? get _zoneValue => _manual ? _zone.text.trim() : _autoZone;

  /// Every invalid field with its message; empty when the form can be saved.
  Map<SiteField, String> _errors(AppLocalizations l10n) {
    final Map<SiteField, String> e = <SiteField, String>{};
    final String name = _name.text.trim();
    if (name.isEmpty) {
      e[SiteField.name] = l10n.siteErrorName;
    } else if (name.length > ObservingSite.maxNameLength) {
      e[SiteField.name] = l10n.siteErrorNameLong(ObservingSite.maxNameLength);
    }
    if (_latValue == null) {
      e[SiteField.latitude] = l10n.siteErrorLatitude;
    }
    if (_lonValue == null) {
      e[SiteField.longitude] = l10n.siteErrorLongitude;
    }
    final double? elev = CoordinateInput.elevation(_elev.text);
    if (elev == null ||
        elev < ObservingSite.minElevationM ||
        elev > ObservingSite.maxElevationM) {
      e[SiteField.elevation] = l10n.siteErrorElevation;
    }
    if (_manual && !TimeZoneRules.isKnown(_zone.text.trim())) {
      e[SiteField.timeZone] = l10n.siteErrorTimeZone;
    }
    return e;
  }

  /// Fills the coordinates (and an empty name) from a place found by name.
  /// Elevation is not part of the answer, so the user is reminded of it.
  Future<void> _findPlace() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final PlaceResult? r = await Navigator.of(context).push<PlaceResult>(
      MaterialPageRoute<PlaceResult>(
        builder: (BuildContext _) =>
            PlaceSearchPage(initialQuery: _name.text.trim()),
      ),
    );
    if (r == null || !mounted) {
      return;
    }
    setState(() {
      _lat.text = CoordinateInput.plain(r.latitudeDeg);
      _lon.text = CoordinateInput.plain(r.longitudeDeg);
      if (_name.text.trim().isEmpty) {
        final String n = r.shortName;
        _name.text = n.length > ObservingSite.maxNameLength
            ? n.substring(0, ObservingSite.maxNameLength)
            : n;
      }
    });
    messenger.showSnackBar(SnackBar(content: Text(l10n.placeFilled)));
  }

  /// Opens the map picker seeded with any valid coordinates already typed.
  Future<void> _pickOnMap() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final PickedCoordinates? picked = await Navigator.of(context)
        .push<PickedCoordinates>(
          MaterialPageRoute<PickedCoordinates>(
            builder: (BuildContext _) => MapPickerPage(
              initialLatitudeDeg: _latValue,
              initialLongitudeDeg: _lonValue,
            ),
          ),
        );
    if (picked == null || !mounted) {
      return;
    }
    setState(() {
      _lat.text = CoordinateInput.plain(picked.latitudeDeg);
      _lon.text = CoordinateInput.plain(picked.longitudeDeg);
    });
    messenger.showSnackBar(SnackBar(content: Text(l10n.mapPicked)));
  }

  Future<void> _save() async {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    setState(() => _showErrors = true);
    if (_errors(l10n).isNotEmpty) {
      return;
    }
    setState(() => _saving = true);
    if (!_manual && _grid == null) {
      final TimeZoneGrid g = await LocationScope.of(context).timeZones.grid;
      if (!mounted) {
        return;
      }
      _grid = g;
    }
    final ObservingSite site = ObservingSite(
      id: widget.site?.id ?? sites.newId(),
      name: _name.text.trim(),
      latitudeDeg: _latValue!,
      longitudeDeg: _lonValue!,
      elevationM: CoordinateInput.elevation(_elev.text)!,
      timeZoneId: _zoneValue!,
      timeZoneManual: _manual,
    );
    try {
      await sites.put(site);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.locationsSaveFailed)));
      if (mounted) {
        setState(() => _saving = false);
      }
      return;
    }
    nav.pop();
  }

  Future<void> _delete() async {
    final ObservingSite site = widget.site!;
    final AppLocalizations l10n = AppLocalizations.of(context);
    final SiteController sites = LocationScope.of(context).sites;
    final NavigatorState nav = Navigator.of(context);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext context) => AlertDialog(
        title: Text(l10n.siteDeleteConfirm(site.name)),
        content: Text(l10n.siteDeleteBody),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: Text(l10n.dialogCancel),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: Text(l10n.siteDeleteAction),
          ),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    try {
      await sites.remove(site.id);
    } on Exception {
      messenger.showSnackBar(SnackBar(content: Text(l10n.locationsSaveFailed)));
      return;
    }
    nav.pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppLocalizations l10n = AppLocalizations.of(context);
    final StarNoteTheme sn = StarNoteTheme.of(context);
    final Palette p = sn.palette;
    final TextTheme text = Theme.of(context).textTheme;
    final Map<SiteField, String> errors = _showErrors
        ? _errors(l10n)
        : const <SiteField, String>{};

    Widget field(
      SiteField f,
      TextEditingController c,
      String label, {
      String? hint,
      bool figures = true,
      TextInputType? keyboard,
    }) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16),
        child: TextField(
          key: ValueKey<SiteField>(f),
          controller: c,
          style: figures ? sn.figures() : text.bodyLarge,
          keyboardType: keyboard,
          decoration: InputDecoration(
            labelText: label,
            hintText: hint,
            errorText: errors[f],
            errorMaxLines: 2,
          ),
          onChanged: (_) => setState(() {}),
        ),
      );
    }

    final DateTime now = (widget.now ?? DateTime.now()).toUtc();
    final String? zone = _zoneValue;
    final bool zoneKnown = zone != null && TimeZoneRules.isKnown(zone);
    final String zoneLine = zoneKnown
        ? '$zone  ${SkyFormat.utcOffset(TimeZoneRules.offsetAt(zone, now))}'
        : SkyFormat.none;
    final String zoneNote = _manual
        ? ''
        : _grid == null
        ? l10n.siteTimeZoneLoading
        : zone == null
        ? l10n.siteTimeZonePending
        : l10n.siteTimeZoneAuto;

    const TextInputType coordinateKeyboard = TextInputType.text;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.site == null ? l10n.siteNewTitle : l10n.siteEditTitle,
        ),
      ),
      body: Align(
        alignment: Alignment.topLeft,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            children: <Widget>[
              Wrap(
                spacing: 8,
                runSpacing: 4,
                children: <Widget>[
                  TextButton(
                    key: const ValueKey<String>('findPlace'),
                    onPressed: _findPlace,
                    child: Text(l10n.placeSearchOpen),
                  ),
                  TextButton(
                    key: const ValueKey<String>('pickOnMap'),
                    onPressed: _pickOnMap,
                    child: Text(l10n.mapPickOpen),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              field(
                SiteField.name,
                _name,
                l10n.siteName,
                hint: l10n.siteNameHint,
                figures: false,
              ),
              field(
                SiteField.latitude,
                _lat,
                l10n.siteLatitude,
                keyboard: coordinateKeyboard,
              ),
              field(
                SiteField.longitude,
                _lon,
                l10n.siteLongitude,
                keyboard: coordinateKeyboard,
              ),
              Padding(
                padding: const EdgeInsets.only(bottom: 16),
                child: Text(l10n.siteCoordinateHelp, style: text.bodySmall),
              ),
              field(
                SiteField.elevation,
                _elev,
                l10n.siteElevation,
                keyboard: const TextInputType.numberWithOptions(
                  signed: true,
                  decimal: true,
                ),
              ),
              const SizedBox(height: 8),
              Text(l10n.siteTimeZone, style: text.labelMedium),
              const SizedBox(height: 4),
              Text(
                zoneLine,
                key: const ValueKey<String>('zoneLine'),
                style: sn.figures(),
              ),
              if (zoneNote.isNotEmpty) Text(zoneNote, style: text.bodySmall),
              const SizedBox(height: 8),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      l10n.siteTimeZoneManual,
                      style: text.bodyMedium,
                    ),
                  ),
                  Switch(
                    key: const ValueKey<String>('manualZone'),
                    value: _manual,
                    onChanged: (bool v) => setState(() {
                      _manual = v;
                      final String? auto = _autoZone;
                      if (v && _zone.text.trim().isEmpty && auto != null) {
                        _zone.text = auto;
                      }
                    }),
                  ),
                ],
              ),
              if (_manual) ...<Widget>[
                const SizedBox(height: 8),
                field(SiteField.timeZone, _zone, l10n.siteTimeZoneField),
              ],
              const SizedBox(height: 16),
              Align(
                alignment: Alignment.centerLeft,
                child: FilledButton(
                  onPressed: _saving ? null : _save,
                  child: Text(l10n.siteSave),
                ),
              ),
              if (widget.site != null) ...<Widget>[
                const SizedBox(height: 32),
                Divider(color: p.rule, height: 1, thickness: AppTheme.hairline),
                const SizedBox(height: 16),
                Align(
                  alignment: Alignment.centerLeft,
                  child: TextButton(
                    onPressed: _delete,
                    style: TextButton.styleFrom(foregroundColor: p.signal),
                    child: Text(l10n.siteDelete),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
